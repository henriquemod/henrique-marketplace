# Chapter 11: Networking

## Core Idea
Data center networks favor redundancy, security, and flexibility far more than the flat networks of development machines — an application needs deliberate work (interface binding, routing awareness, virtual-IP failover handling) to behave properly there.

## Frameworks Introduced

- **Multihomed Servers** — nearly every data center server has multiple IP addresses and lives on several networks at once; this is the most striking difference from dev/QA machines.
  - When to use: assume it for every production deployment. Typical layout: two production interfaces (to different switches, load-balanced or a failover pair — meaning multiple DNS names reach one host), a backup interface (backups run at full throttle and will saturate any shared network), and an administrative interface (so SSH and admin services are unreachable from the production network).
  - How:
    1. Never bind server sockets to all interfaces — the default for most APIs. In Java, three of ServerSocket's four constructors bind everywhere; only the long form takes a local address. Binding wide open accepts admin connections from the production network or serves production traffic over the backup network.
    2. Don't rely on `InetAddress.getLocalHost()` — on a multihomed box it returns whichever address the internal hostname maps to, which could be any interface.
    3. Therefore: make bind interfaces configurable properties of the application; the app must be told its own names/addresses.
  - Why it works: separating admin, backup, and production traffic onto their own networks is both a security boundary and a performance protection — users of other applications don't suffer when this server is backed up.

- **Virtual IP Addresses** — an IP address that can migrate from one NIC to another; exactly one server claims it at any time.
  - When to use: getting high availability from applications that can only be active on one server at a time (commonly active/passive database clusters). A cluster server (HP ServiceGuard, Veritas Cluster Server, Microsoft Cluster Server) detects a missed heartbeat, mounts filesystems, starts the app on the surviving node, and takes over the virtual IP by re-associating it with a new MAC address and advertising the new route via ARP.
  - How (client side — this is the part that touches your code):
    1. Connect only to the DNS name of the virtual IP, never to either node's hostname.
    2. Failover cannot migrate in-memory state: uncommitted transactions are lost. Some drivers (Oracle JDBC/ODBC) re-execute aborted *queries* automatically, but updates, inserts, and stored-procedure calls cannot be repeated automatically — expect a SQLException on failover.
    3. Any call through a virtual IP must tolerate the next TCP packet going to a different interface than the last: handle the resulting IOExceptions differently from "destination unreachable," and retry against the new node — bounded by Circuit Breaker (Pattern 5.2) safety limits.
  - Failure mode: treating a VIP failover error as a plain network failure, or retrying unbounded.

## Key Concepts
- **Multihomed server**: a server with more than one IP address, existing on several networks simultaneously.
- **Bonding (teaming)**: multiple physical interfaces sharing one IP address; the OS sends each packet over exactly one interface, balancing outbound traffic or preferring a link. Bonding across different switches needs switch-side configuration or you create a routing loop.
- **Backup network**: a dedicated segment (separate switches or VLANs) that keeps full-throttle backup traffic off production links.
- **Administrative network**: a secured network to which admin services (SSH) are exclusively bound — protection even if a firewall is breached.
- **Virtual IP (cluster flavor)**: a migrating address moved between cluster members on failover.
- **Virtual IP (load-balancer flavor)**: a service address multiplexing many services onto fewer physical interfaces; the term is overloaded, and the two overlap since load balancers come in pairs.
- **Cluster server**: a controller application running across servers ensuring a "package" (application + filesystems + IP address) runs exactly once somewhere in the cluster; the clustered app is usually unaware.
- **Spam cannon**: a high-volume vendor email service, typically fed by an XML feed — an example of a distant third-party integration needing explicit routing (via back-end interface and VPN, not the public Internet).

## Mental Models
- **Assume every production box has four names**: production (possibly two), backup, and admin — and ask which of them your socket should answer on. The answer is never "all."
- **Treat routing as part of every integration point**: for each remote system, record destination name, address, and desired route (you'll need it for firewall rules anyway); getting it wrong risks reduced availability or exposure of customer data.
- **Think of a VIP as a door that can silently lead to a different room**: the same name, a different machine mid-conversation — code the retry, expect the exception.

## Anti-patterns
- **Binding to all interfaces**: the API default that exposes production services on admin/backup networks and vice versa.
- **`getLocalHost()` on a multihomed machine**: returns an arbitrary interface's address depending on local naming conventions.
- **Routing third-party traffic over the public Internet** when it should traverse the back-end interface through a VPN.
- **Assuming the connection survives failover**: in-flight, nonpersistent state is gone; only some drivers replay only queries.

## Code Examples

Binding a Java ServerSocket to one specific interface (the only constructor form that does):

```java
InetAddress addr = InetAddress.getByName("alpha.example.com");
ServerSocket socket = new ServerSocket(80, 50, addr);
Socket local = socket.accept();
```

Without `addr`, the socket listens on every interface of the server.

## Key Takeaways
1. Production servers are multihomed; make listen addresses explicit, configurable properties.
2. Bind admin functions to the admin network only; keep backup traffic off production segments.
3. Document the desired route for every integration point — someone will need it for firewall rules.
4. Access clustered services only through their virtual IP's DNS name, and write clients that expect and handle failover exceptions with bounded retries.
5. Uncommitted state does not survive VIP failover; only idempotent reads can be replayed automatically.

## Connects To
- **Ch 5 (Circuit Breaker, Pattern 5.2)**: bounds the retries a VIP-failover handler is allowed.
- **Ch 13 (Availability)**: load balancers' service-address VIPs and cluster servers reappear as availability building blocks.
- **Ch 12 (Security)**: least privilege and the admin network are complementary containment layers.
- **Ch 15 (Design Summary)**: restates bind-correctly and use-VIPs as core design obligations.
- **Modern practice**: cloud security groups/subnets and Kubernetes services play the roles of admin VLANs and VIPs; the bind-address and failover-tolerance lessons are unchanged.
