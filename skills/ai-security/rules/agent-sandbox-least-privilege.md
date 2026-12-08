---
title: Sandbox Agents and Scope Their Credentials
impact: CRITICAL
impactDescription: limits blast radius of a compromised or confused agent
tags: agent, sandbox, least-privilege
---

## Sandbox Agents and Scope Their Credentials

**Impact: CRITICAL (limits blast radius of a compromised or confused agent)**

Agents running on the host with personal admin cloud keys can destroy production. Prefer Docker/devcontainers/micro-VMs, ephemeral least-privilege tokens, and no production admin credentials in the agent environment.

**Incorrect (host agent with prod admin keys):**

```bash
export AWS_ACCESS_KEY_ID=AKIA_ADMIN...
export AWS_SECRET_ACCESS_KEY=...
claude --dangerously-skip-permissions
```

**Correct (assume a short-lived role, then pass only those STS keys):**

```bash
creds=$(aws sts assume-role \
  --role-arn arn:aws:iam::123456789012:role/AgentReadOnlyStaging \
  --role-session-name agent-session \
  --duration-seconds 900 \
  --query 'Credentials.[AccessKeyId,SecretAccessKey,SessionToken]' \
  --output text)
read -r AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN <<<"$creds"
export AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN
docker run --rm -it -v "$PWD:/work" -w /work \
  -e AWS_ACCESS_KEY_ID="$AWS_ACCESS_KEY_ID" \
  -e AWS_SECRET_ACCESS_KEY="$AWS_SECRET_ACCESS_KEY" \
  -e AWS_SESSION_TOKEN="$AWS_SESSION_TOKEN" \
  agent-image:locked
# Docker copies -e VAR from the client only when VAR is exported; otherwise the
# container starts without the STS keys. 900s is a short session; no production
# admin keys; no host Docker socket unless required. Setting only AWS_ROLE_ARN
# does not mint AccessKeyId, SecretAccessKey, or SessionToken.
```

Pair with network egress allow-lists where the platform supports them (e.g. Copilot cloud agent firewall).

Reference: [OWASP AI Agent Security Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/AI_Agent_Security_Cheat_Sheet.html), [Copilot risks and mitigations](https://docs.github.com/en/copilot/concepts/security-governance-and-network-settings/risks-and-mitigations), [docker run environment variables](https://docs.docker.com/reference/cli/docker/container/run/)
