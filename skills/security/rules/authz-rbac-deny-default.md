---
title: Deny-by-Default RBAC or ABAC
impact: CRITICAL
impactDescription: enterprise roles without isAdmin sprawl
tags: authz, rbac, abac
---

## Deny-by-Default RBAC or ABAC

**Impact: CRITICAL (enterprise roles without isAdmin sprawl)**

A boolean `isAdmin` collapses when customers need custom roles. Default: deny-by-default RBAC with explicit permissions and role-to-permission maps. Escape hatch: add ABAC attributes (tenant, region) when a customer needs them. Check function-level authorization on every privileged route.

**Incorrect (boolean admin flag):**

```typescript
if (!user.isAdmin) throw new ForbiddenError();
await deleteWorkspace(workspaceId); // every admin can do everything
```

**Correct (permission check on the action):**

```typescript
type Permission = 'invoice:read' | 'invoice:write' | 'workspace:delete' | 'billing:manage';

function authorize(actor: Actor, permission: Permission, resource?: Resource): void {
  if (!policy.allows(actor, permission, resource)) {
    throw new ForbiddenError();
  }
}

authorize(req.actor, 'workspace:delete', workspace);
await deleteWorkspace(workspace.id);
```

Reference: [OWASP ASVS 5.0](https://asvs.owasp.org/), [OWASP Top 10 A01 Broken Access Control](https://owasp.org/projects/top-ten)
