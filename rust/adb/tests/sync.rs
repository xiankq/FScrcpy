use interop_adb::{Client, Error, OperationOptions, sync::RemotePath};
use tokio::{
    io::{AsyncReadExt, AsyncWriteExt},
    net::{TcpListener, TcpStream},
};

async fn expect_request(stream: &mut TcpStream, request: &str) {
    let expected = format!("{:04x}{request}", request.len());
    let mut received = vec![0; expected.len()];
    stream.read_exact(&mut received).await.unwrap();
    assert_eq!(received, expected.as_bytes());
}

async fn handshake(listener: &TcpListener) {
    let (mut transport, _) = listener.accept().await.unwrap();
    expect_request(&mut transport, "host:tport:serial:device").await;
    transport
        .write_all(b"OKAY\x01\0\0\0\0\0\0\0")
        .await
        .unwrap();

    let (mut features, _) = listener.accept().await.unwrap();
    expect_request(&mut features, "host-transport-id:1:features").await;
    features.write_all(b"OKAY0000").await.unwrap();
}

#[tokio::test]
async fn a_service_open_retires_the_exact_transport_when_the_server_says_it_is_offline() {
    let listener = TcpListener::bind("127.0.0.1:0").await.unwrap();
    let address = listener.local_addr().unwrap();
    let server = tokio::spawn(async move {
        handshake(&listener).await;
        let (mut service, _) = listener.accept().await.unwrap();
        expect_request(&mut service, "host:transport-id:1").await;
        service.write_all(b"FAIL000edevice offline").await.unwrap();
    });

    let client = Client::connect_server(address, "device", OperationOptions::default())
        .await
        .unwrap();
    let result = client.open("sync:", OperationOptions::default()).await;
    server.await.unwrap();
    assert!(matches!(result, Err(Error::Closed)));
    assert!(client.is_closed());
}

#[tokio::test]
async fn pull_checks_transport_when_the_official_server_ends_mid_packet() {
    for transport_lost in [true, false] {
        pull_ends_mid_packet(transport_lost).await;
    }
}

async fn pull_ends_mid_packet(transport_lost: bool) {
    let listener = TcpListener::bind("127.0.0.1:0").await.unwrap();
    let address = listener.local_addr().unwrap();
    let (finished, no_probe) = tokio::sync::oneshot::channel::<()>();
    let server = tokio::spawn(async move {
        handshake(&listener).await;
        let (mut sync, _) = listener.accept().await.unwrap();
        expect_request(&mut sync, "host:transport-id:1").await;
        sync.write_all(b"OKAY").await.unwrap();
        expect_request(&mut sync, "sync:").await;
        sync.write_all(b"OKAY").await.unwrap();
        let mut recv = [0; 13];
        sync.read_exact(&mut recv).await.unwrap();
        assert_eq!(&recv, b"RECV\x05\0\0\0/file");
        sync.write_all(b"DATA\x04\0\0\0ab").await.unwrap();
        drop(sync);

        let (mut probe, _) = tokio::select! {
            socket = listener.accept() => socket.unwrap(),
            _ = no_probe => return,
        };
        expect_request(&mut probe, "host:transport-id:1").await;
        if transport_lost {
            probe.write_all(b"FAIL000edevice offline").await.unwrap();
        } else {
            probe.write_all(b"OKAY").await.unwrap();
            expect_request(&mut probe, "sync:").await;
            probe.write_all(b"OKAY").await.unwrap();
        }
    });

    let client = Client::connect_server(address, "device", OperationOptions::default())
        .await
        .unwrap();
    let mut sync = client.sync(OperationOptions::default()).await.unwrap();
    let path = RemotePath::new(b"/file").unwrap();
    let result = sync.pull(&path, &mut tokio::io::sink(), 4).await;
    drop(finished);
    server.await.unwrap();
    if transport_lost {
        assert!(matches!(result, Err(Error::Closed)), "{result:?}");
    } else {
        assert!(matches!(result, Err(Error::Protocol(_))), "{result:?}");
    }
    assert_eq!(client.is_closed(), transport_lost);
}
