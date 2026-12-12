# Security

Do not post account names, passwords, server credentials, private tickets/chat or SavedVariables in public reports. Use GitHub private vulnerability reporting if enabled on the public repository. Ordinary redacted compatibility bugs may use the issue form.

The addon cannot grant server privileges. Server RBAC remains authoritative. Its transport accepts only the own sender, expected prefix/channel/counter/session; this is correlation, not cryptographic authentication against other installed client code. Coexistence with other tools using the same AzerothCore counter protocol requires native testing.

No HTTP/SSH/SQL/Docker access exists in runtime. Publication tooling may download a hash-pinned public compatibility fixture. Uncertain mutations are not retried. Native cap defects require server corrections.
