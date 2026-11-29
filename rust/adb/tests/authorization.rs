use std::time::Duration;

use interop_adb::{
    AuthorizationPrompt, Client, ConnectOptions, Error, Identity, OperationOptions,
    protocol::{self, Frame},
};
use tokio::io::DuplexStream;

const KEY: &str = include_str!("fixtures/adb_identity.pem");
const TOKEN: u32 = 1;
const SIGNATURE: u32 = 2;
const PUBLIC_KEY: u32 = 3;

fn options() -> ConnectOptions {
    ConnectOptions {
        identity: Some(Identity::from_pem(KEY).unwrap()),
        request_authorization: true,
        operations: OperationOptions {
            timeout: Duration::from_secs(60),
            ..Default::default()
        },
        ..Default::default()
    }
}

/// 模拟未信任该密钥的 adbd：每次新的 CNXN 都重新索要签名，拒绝签名后等待用户在手机上确认。
/// 用户点「拒绝」时 adbd 不回任何包，返回本次收到的公钥。
async fn untrusted_adbd(mut device: DuplexStream) -> Vec<u8> {
    let connect = Frame::read(&mut device, 1 << 20, true).await.unwrap();
    assert_eq!(connect.command, protocol::CNXN);
    for expected in [SIGNATURE, PUBLIC_KEY] {
        Frame::new(protocol::AUTH, TOKEN, 0, vec![7; 20])
            .write(&mut device)
            .await
            .unwrap();
        let reply = Frame::read(&mut device, 1 << 20, true).await.unwrap();
        assert_eq!((reply.command, reply.arg0), (protocol::AUTH, expected));
        if expected == PUBLIC_KEY {
            // 保持传输打开但不回包，等同于手机上点了「拒绝」或未处理弹窗。
            tokio::spawn(async move {
                let _held = device;
                std::future::pending::<()>().await;
            });
            return reply.payload;
        }
    }
    unreachable!()
}

// 防回归：USB 首次授权被拒绝后，握手只报告“超时”，应用无法提示用户去手机上重新允许。
#[tokio::test(start_paused = true)]
async fn denied_prompt_reports_authorization_instead_of_timeout() {
    let (host, device) = tokio::io::duplex(1 << 16);
    let adbd = tokio::spawn(untrusted_adbd(device));
    let result = Client::connect_transport(host, options()).await;
    assert!(!adbd.await.unwrap().is_empty());
    assert!(matches!(result, Err(Error::AuthorizationRequired)));
}

// 防回归：拒绝后重试必须在新传输上重新发起 CNXN 并再次提交公钥，手机才会再次弹出授权提示。
#[tokio::test(start_paused = true)]
async fn retry_after_denial_offers_the_public_key_again() {
    let mut offered = Vec::new();
    for _ in 0..2 {
        let (host, device) = tokio::io::duplex(1 << 16);
        let adbd = tokio::spawn(untrusted_adbd(device));
        let result = Client::connect_transport(host, options()).await;
        assert!(matches!(result, Err(Error::AuthorizationRequired)));
        offered.push(adbd.await.unwrap());
    }
    assert_eq!(offered[0], offered[1]);
}

#[tokio::test(start_paused = true)]
async fn silent_device_before_any_key_offer_stays_a_timeout() {
    let (host, _device) = tokio::io::duplex(1 << 16);
    let result = Client::connect_transport(host, options()).await;
    assert!(matches!(result, Err(Error::Timeout)));
}

// 防回归：提交公钥后应用要立刻显示「请在手机上点允许」，不能等 60 秒超时才告诉用户。
#[tokio::test(start_paused = true)]
async fn prompt_is_signalled_as_soon_as_the_public_key_is_offered() {
    let (host, device) = tokio::io::duplex(1 << 16);
    let prompt = AuthorizationPrompt::new();
    let mut options = options();
    options.authorization_prompt = prompt.clone();
    let adbd = tokio::spawn(untrusted_adbd(device));
    let connecting = tokio::spawn(Client::connect_transport(host, options));
    assert!(!prompt.is_shown());
    adbd.await.unwrap();
    tokio::time::timeout(Duration::from_secs(1), prompt.shown())
        .await
        .expect("prompt signalled before the handshake times out");
    assert!(!connecting.is_finished());
    connecting.abort();
}
