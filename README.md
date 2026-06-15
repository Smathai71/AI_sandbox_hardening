# AI Sandbox Hardening

A comprehensive guide and configuration toolkit for hardening sandbox environments to safely execute untrusted AI agents and models with minimal blast radius.

## Project Overview

This project provides production-ready Linux configurations and deployment scripts to isolate and monitor untrusted AI workloads using:

- **Linux auditd** - Structural monitoring for anomalous process behavior
- **systemd hardening** - Advanced capability restrictions and filesystem isolation
- **Network containment** - Restrict agent network access to approved endpoints
- **System call filtering** - Limit the syscall surface exposed to the agent runtime

## Why This Matters

AI agents and large language models can execute arbitrary code within their runtime environments. This project provides defense-in-depth controls to:

✅ Prevent privilege escalation attempts  
✅ Monitor and audit all system modifications  
✅ Isolate network access to approved endpoints  
✅ Restrict dangerous system calls  
✅ Contain filesystem access to sandboxed directories  
✅ Protect the host kernel from tampering  

## Project Structure

```
ai-sandbox-hardening/
├── configs/
│   ├── audit.rules              # auditd configuration for monitoring
│   ├── ai-agent-sandbox.service # systemd hardening profile
│   └── sysctl-hardening.conf    # kernel parameter hardening
├── scripts/
│   └── deploy-sandbox.sh        # Automated deployment script
├── README.md                    # This file
└── LICENSE                      # Project license
```

## Configuration Files

### 1. audit.rules

Implements structural monitoring using Linux auditd to capture:
- Anomalous child processes spawned by the sandbox
- System modifications (passwd, resolv.conf)
- Unauthorized file access attempts
- Network socket creation and DNS modifications
- Privilege escalation attempts

**Key monitoring rules:**
- Track Python3 and Bash execution paths
- Monitor socket/connect syscalls for network activity
- Watch /etc/passwd and /etc/resolv.conf for mutations
- Flag setuid/setgid privilege escalation attempts

### 2. ai-agent-sandbox.service

Advanced systemd unit configuration providing:
- **Capability Restriction**: Drops all unnecessary Linux capabilities
- **Filesystem Isolation**: Strict read-only system files, isolated /tmp and /dev
- **System Call Filtering**: Whitelist approach limiting syscalls to @system-service
- **Network Containment**: IPAddressDeny=any with explicit Allow rules
- **Process Hardening**: NoNewPrivileges, ProtectKernelTunables, etc.

### 3. sysctl-hardening.conf

Kernel parameter hardening to:
- Disable magic SysRq key
- Harden kptr_restrict and dmesg_restrict
- Enable execshield and ASLR
- Disable IP forwarding and source packet routing
- Increase entropy through kernel hardening

## Installation & Deployment

### Prerequisites

- Linux system (Ubuntu 20.04+, CentOS 8+, or equivalent)
- Root access for system configuration
- auditd package installed
- systemd (version 230+)

### Quick Start

1. **Clone this repository:**
```bash
git clone https://github.com/Smathai71/AI_sandbox_hardening.git
cd ai-sandbox-hardening
```

2. **Review the configurations:**
```bash
cat configs/audit.rules
cat configs/ai-agent-sandbox.service
cat configs/sysctl-hardening.conf
```

3. **Deploy automatically:**
```bash
sudo bash scripts/deploy-sandbox.sh
```

Or deploy manually:

```bash
# Create sandbox user and group
sudo useradd -r -d /var/lib/ai-sandbox -s /bin/false ai-sandbox-user
sudo groupadd -f ai-sandbox-group
sudo usermod -a -G ai-sandbox-group ai-sandbox-user

# Create sandbox workspace
sudo mkdir -p /var/lib/ai-sandbox/workspace
sudo chown -R ai-sandbox-user:ai-sandbox-group /var/lib/ai-sandbox
sudo chmod 750 /var/lib/ai-sandbox

# Install auditd rules
sudo cp configs/audit.rules /etc/audit/rules.d/ai-sandbox.rules
sudo service auditd restart

# Install systemd service
sudo cp configs/ai-agent-sandbox.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable ai-agent-sandbox.service

# Apply kernel hardening
sudo sysctl -p configs/sysctl-hardening.conf
```

## Monitoring & Verification

### Check sandbox service status:
```bash
sudo systemctl status ai-agent-sandbox.service
sudo systemctl start ai-agent-sandbox.service
```

### View audit logs:
```bash
sudo ausearch -k ai_runtime_exec
sudo ausearch -k ai_network_socket
sudo ausearch -k priv_escalation
```

### Verify systemd hardening:
```bash
sudo systemd-analyze security ai-agent-sandbox.service
```

## Security Considerations

⚠️ **This is defense-in-depth, not a silver bullet:**

- Sandbox restrictions should be layered with application-level controls
- Regularly audit logs for attempted privilege escalations
- Keep the Linux kernel and auditd up to date
- Test new AI workloads in a staging environment first
- Monitor resource usage (CPU, memory, disk) to detect anomalous behavior

## Best Practices

1. **Least Privilege**: Only grant the minimal capabilities the AI agent needs
2. **Network Isolation**: Whitelist specific API endpoints, deny everything else
3. **Audit Everything**: Enable auditd and monitor logs proactively
4. **Defense in Depth**: Combine these configs with container/VM isolation
5. **Regular Updates**: Keep security patches current for kernel and auditd
6. **Testing**: Validate sandbox restrictions don't break intended functionality

## Troubleshooting

**Q: Service fails to start with "Operation not permitted"**  
A: Check that all hardening restrictions align with your AI agent's requirements. Audit logs will show which syscalls are being blocked.

**Q: High CPU usage from auditd**  
A: Adjust audit buffer size in audit.rules. Reduce logging scope if needed.

**Q: Cannot write to /var/lib/ai-sandbox/workspace**  
A: Verify user/group ownership and permissions. Run: `ls -la /var/lib/ai-sandbox/`

## Contributing

Contributions welcome! Please:
- Test configurations in staging environments
- Document security implications of changes
- Include audit log examples for new rules
- Follow Linux kernel hardening best practices

## References

- [Linux Audit Framework](https://access.redhat.com/documentation/en-us/red_hat_enterprise_linux/8/html/security_guide/system-monitoring_security-guide)
- [systemd.exec Security Hardening](https://www.freedesktop.org/software/systemd/man/systemd.exec.html)
- [Linux Kernel Hardening](https://www.kernel.org/doc/html/latest/admin-guide/security-hardening.html)
- [OWASP Secure Coding](https://owasp.org/www-project-secure-coding-practices/)

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Disclaimer

This project provides security hardening configurations. No security measure is 100% effective. Always conduct proper threat modeling and testing for your specific use case. The authors assume no liability for misuse or incomplete implementation.

---

**Last Updated:** 2026-06-15  
**Status:** Production-Ready  
**Maintenance:** Active