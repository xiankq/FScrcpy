use interop_adb::{
    Client, DeviceInfo, OperationOptions,
    protocol::{self, Frame},
};
use std::time::Duration;
use tokio::io::duplex;

#[tokio::test]
async fn a_video_frame_read_in_pieces_returns_one_credit_update_per_adb_packet() {
    let (transport, mut peer) = duplex(4096);
    let client = Client::from_negotiated_transport_with_burst(
        transport,
        DeviceInfo {
            version: protocol::VERSION,
            max_payload: 4096,
            banner: String::new(),
            features: ["delayed_ack".into()].into(),
        },
        true,
    )
    .unwrap();
    let (stream, _) = tokio::join!(
        client.open("localabstract:video", OperationOptions::default()),
        async {
            let open = Frame::read(&mut peer, 4096, true).await.unwrap();
            assert_eq!(open.command, protocol::OPEN);
            let local = open.arg0;
            Frame::new(protocol::OKAY, 1, local, 65536i32.to_le_bytes().to_vec())
                .write(&mut peer)
                .await
                .unwrap();
            Frame::new(protocol::WRTE, 1, local, vec![0; 12 + 768])
                .write(&mut peer)
                .await
                .unwrap();
        }
    );
    let mut stream = stream.unwrap();
    stream.read_exact(&mut [0; 1]).await.unwrap();
    stream.read_exact(&mut [0; 11]).await.unwrap();
    stream.read_exact(&mut [0; 768]).await.unwrap();

    let ack = tokio::time::timeout(Duration::from_secs(1), Frame::read(&mut peer, 4096, true))
        .await
        .unwrap()
        .unwrap();
    assert_eq!(ack.command, protocol::OKAY);
    assert_eq!(ack.payload, (12 + 768i32).to_le_bytes());
}
