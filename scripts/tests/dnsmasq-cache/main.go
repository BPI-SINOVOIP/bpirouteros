// Run with go run main.go /path/to/dnsmasq. Only uses loopback.
package main

import (
	"bytes"
	"encoding/binary"
	"fmt"
	"net"
	"os"
	"os/exec"
	"strings"
	"sync/atomic"
	"syscall"
	"time"
)

func check(err error) {
	if err != nil {
		panic(err)
	}
}
func wire(name string) []byte {
	var b []byte
	for _, s := range strings.Split(name, ".") {
		b = append(b, byte(len(s)))
		b = append(b, s...)
	}
	return append(b, 0)
}

func rr(owner []byte, typ byte, data []byte) []byte {
	return append(append(owner, 0, typ, 0, 1, 0, 0, 0, 60, 0, byte(len(data))), data...)
}
func response(q []byte) []byte {
	end := bytes.IndexByte(q[12:], 0) + 17
	typ := q[end-3]
	a := append([]byte{}, q[:end]...)
	a[2] = 0x81
	a[3] = 0x80
	a[7] = 1
	a[11] = 0
	owner := []byte{192, 12}
	if bytes.HasPrefix(q[12:], []byte("\x05alias")) {
		target := wire(fmt.Sprintf("t%d.ad.example.org", typ))
		a[7]++
		a = append(a, rr(owner, 5, target)...)
		owner = target
	}
	data := []byte{0, 1, 0}
	if typ == 1 {
		data = []byte{192, 0, 2, 33}
	}
	if typ == 28 {
		data = net.ParseIP("2001:db8::33")
	}
	return append(a, rr(owner, typ, data)...)
}

func run(bin string) bool {
	up, err := net.ListenPacket("udp4", "127.0.0.1:0")
	check(err)
	defer up.Close()
	var requests atomic.Int32
	go func() {
		q := make([]byte, 2048)
		for {
			n, peer, e := up.ReadFrom(q)
			if e != nil {
				return
			}
			if n < 17 || bytes.IndexByte(q[12:n-4], 0) < 0 {
				continue
			}
			requests.Add(1)
			up.WriteTo(response(q[:n]), peer)
		}
	}()
	addr := "127.0.0.1:39762"
	cmd := exec.Command(bin, "-d", "-C", "/dev/null", "-a", "127.0.0.1", "-z", "-h", "-R", "--cache-size=1000", "-p", "39762", "--server="+strings.Replace(up.LocalAddr().String(), ":", "#", 1), "--server=/ad.example.org/", "--server=/ok.ad.example.org/#")
	cmd.Stderr = os.Stderr
	check(cmd.Start())
	defer func() { cmd.Process.Signal(syscall.SIGTERM); cmd.Wait() }()
	time.Sleep(200 * time.Millisecond)
	ok := true
	for _, typ := range []byte{1, 28, 64, 65} {
		test := func(name string, rcode, answers int) {
			c, e := net.DialTimeout("udp4", addr, time.Second)
			check(e)
			defer c.Close()
			c.SetDeadline(time.Now().Add(time.Second))
			q := append([]byte{0, 7, 1, 0, 0, 1, 0, 0, 0, 0, 0, 0}, wire(name)...)
			_, e = c.Write(append(q, 0, typ, 0, 1))
			check(e)
			b := make([]byte, 2048)
			n, e := c.Read(b)
			check(e)
			if n < 12 || int(b[3]&15) != rcode || int(binary.BigEndian.Uint16(b[6:])) != answers {
				fmt.Printf("FAIL %s type=%d response=%x\n", name, typ, b[:n])
				ok = false
			}
		}
		target := fmt.Sprintf("t%d.ad.example.org", typ)
		test(target, 3, 0)
		test("alias.example.org", 0, 2)
		test(target, 3, 0)
		test("ok.ad.example.org", 0, 1)
		if typ == 1 || typ == 28 {
			before := requests.Load()
			test("ok.ad.example.org", 0, 1)
			if requests.Load() != before {
				fmt.Println("FAIL positive cache", typ)
				ok = false
			}
		}
	}
	return ok
}
func main() {
	if !run(os.Args[1]) {
		os.Exit(1)
	}
	fmt.Println("PASS direct denial after alias answers and normal address caching")
}
