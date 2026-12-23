using System;
using System.Collections.Generic;
using System.IO;
using System.Net;
using System.Net.NetworkInformation;
using System.Net.Sockets;
using System.Runtime.InteropServices;
using System.Threading;

namespace Esilio {
    public sealed class TestoBluetooth : IDisposable {
        static readonly Guid ServiceId = new Guid("867871e6-798c-4c8d-b8ea-d8710728a931");
        const AddressFamily AF_BTH = (AddressFamily)32;
        const int RFCOMM = 3, NS_BTH = 16, RNRSERVICE_REGISTER = 0, RNRSERVICE_DELETE = 2;
        const SocketOptionName SO_BTH_AUTHENTICATE = unchecked((SocketOptionName)0x80000001);
        const SocketOptionName SO_BTH_ENCRYPT = (SocketOptionName)2;

        // ws2bth.h packs SOCKADDR_BTH without padding. The 64-bit Bluetooth
        // address starts at byte 2, followed by a GUID and the 32-bit port.
        sealed class Endpoint : EndPoint {
            readonly SocketAddress address;
            public Endpoint() {
                address = new SocketAddress(AF_BTH, 30);
                BitConverter.TryWriteBytes(address.Buffer.Span.Slice(26), uint.MaxValue); // BT_PORT_ANY
            }
            Endpoint(SocketAddress value) => address = value;
            public ulong Mac => BitConverter.ToUInt64(address.Buffer.Span.Slice(2));
            public override AddressFamily AddressFamily => AF_BTH;
            public override SocketAddress Serialize() => address;
            public override EndPoint Create(SocketAddress value) {
                if (value.Family != AF_BTH || value.Size != 30)
                    throw new SocketException((int)SocketError.InvalidArgument);
                return new Endpoint(value);
            }
        }

        [StructLayout(LayoutKind.Sequential)]
        struct Address { public IntPtr Pointer; public int Size; }
        [StructLayout(LayoutKind.Sequential)]
        struct CSAddrInfo { public Address Local, Remote; public int Type, Protocol; }
        [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)]
        struct WsaQuerySet {
            public int Size;
            public string Name;
            public IntPtr ServiceClassId, Version, Comment;
            public int NameSpace;
            public IntPtr Provider, Context;
            public int ProtocolCount;
            public IntPtr Protocols, QueryString;
            public int AddressCount;
            public IntPtr Addresses;
            public int Flags;
            public IntPtr Blob;
        }
        // BLUETOOTH_DEVICE_INFO also contains two SYSTEMTIMEs and 248 WCHARs.
        [StructLayout(LayoutKind.Sequential, Size=560)]
        struct Device {
            public uint Size;
            public ulong Mac;
            public uint Class, Connected, Remembered, Authenticated;
        }
        [DllImport("ws2_32.dll", ExactSpelling=true, SetLastError=true)]
        static extern int WSASetServiceW([In] ref WsaQuerySet query, int operation, int flags);
        [DllImport("bthprops.cpl", ExactSpelling=true)]
        static extern uint BluetoothGetDeviceInfo(IntPtr radio, ref Device device);

        readonly HashSet<ulong> allowed = new HashSet<ulong>();
        readonly Socket listener;
        readonly byte[] local;
        bool disposed;
        public ulong Peer { get; private set; }

        public TestoBluetooth(string[] macs) {
            if (macs == null || macs.Length < 1 || macs.Length > 2)
                throw new ArgumentException("Indica uno o due tablet Bluetooth.", nameof(macs));
            foreach (string mac in macs) {
                if (!PhysicalAddress.TryParse(mac, out var address) || address.GetAddressBytes().Length != 6)
                    throw new ArgumentException("Indirizzo Bluetooth del tablet non valido.", nameof(macs));
                allowed.Add(Convert.ToUInt64(address.ToString(), 16));
            }

            listener = new Socket(AF_BTH, SocketType.Stream, (ProtocolType)RFCOMM);
            try {
                listener.Bind(new Endpoint());
                listener.SetSocketOption((SocketOptionLevel)RFCOMM, SO_BTH_AUTHENTICATE, 1);
                listener.SetSocketOption((SocketOptionLevel)RFCOMM, SO_BTH_ENCRYPT, 1);
                listener.Blocking = false;
                listener.Listen(2);
                local = listener.LocalEndPoint.Serialize().Buffer.ToArray();
                SetService(RNRSERVICE_REGISTER);
            } catch {
                listener.Dispose();
                throw;
            }
        }

        // The Bluetooth namespace indexes the SDP record by protocol and port.
        // Use the same bound address for registration and deletion.
        void SetService(int operation) {
            GCHandle id = default, address = default, info = default;
            try {
                id = GCHandle.Alloc(ServiceId, GCHandleType.Pinned);
                address = GCHandle.Alloc(local, GCHandleType.Pinned);
                var endpoint = new Address { Pointer=address.AddrOfPinnedObject(), Size=local.Length };
                info = GCHandle.Alloc(new CSAddrInfo {
                    Local=endpoint, Remote=endpoint, Type=(int)SocketType.Stream, Protocol=RFCOMM
                }, GCHandleType.Pinned);
                var query = new WsaQuerySet {
                    Size=Marshal.SizeOf<WsaQuerySet>(), Name="Esilio", NameSpace=NS_BTH,
                    ServiceClassId=id.AddrOfPinnedObject(), AddressCount=1, Addresses=info.AddrOfPinnedObject()
                };
                if (WSASetServiceW(ref query, operation, 0) != 0)
                    throw new SocketException(Marshal.GetLastWin32Error());
            } finally {
                if (info.IsAllocated) info.Free();
                if (address.IsAllocated) address.Free();
                if (id.IsAllocated) id.Free();
            }
        }

        public void Step(Func<Stream, byte> handle) {
            ArgumentNullException.ThrowIfNull(handle);
            if (!listener.Poll(200_000, SelectMode.SelectRead)) return;
            Socket peer;
            try {
                peer = listener.Accept();
            } catch (SocketException e) when (e.SocketErrorCode is SocketError.WouldBlock or
                SocketError.HostDown or SocketError.ConnectionAborted or SocketError.ConnectionReset) {
                return; // A cancelled or unauthenticated connection.
            }
            using (peer) {
                if (peer.RemoteEndPoint is not Endpoint remote || !allowed.Contains(remote.Mac)) return;
                var device = new Device { Size=(uint)Marshal.SizeOf<Device>(), Mac=remote.Mac };
                if (BluetoothGetDeviceInfo(IntPtr.Zero, ref device) != 0 || device.Authenticated == 0) return;

                // Bound the entire exchange even if the request arrives one byte at a time.
                using var deadline = new Timer(_ => peer.Dispose(), null, 3000, Timeout.Infinite);
                try {
                    peer.Blocking = true;
                    using var stream = new NetworkStream(peer, FileAccess.Read, ownsSocket:false);
                    Peer = remote.Mac;
                    byte response = handle(stream);
                    peer.Send(new[] { response });
                } catch (Exception) {
                    // A failed request gets no acknowledgement. Keep listening for the next tablet.
                } finally {
                    Peer = 0;
                }
            }
        }

        public void Dispose() {
            if (disposed) return;
            disposed = true;
            try { SetService(RNRSERVICE_DELETE); }
            finally { listener.Dispose(); }
        }
    }
}
