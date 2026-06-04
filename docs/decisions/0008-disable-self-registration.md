# 0008 Disable Self-Registration

Date: 2026-06-04

## Status

Accepted

## Context

By default, Forgejo allows anyone to register an account on the instance (self-registration). For a private or corporate deployment like `git.vbtechx.com`, allowing open registration poses a security risk, potential resource exhaustion, and unauthorized access. Access control needs to be restricted so that accounts can only be created by administrators.

## Decision

Disable self-registration and OpenID-based signups on the Forgejo server by updating `app.ini`:
1. Set `DISABLE_REGISTRATION = true` under `[service]`.
2. Set `ENABLE_OPENID_SIGNUP = false` under `[openid]`.

## Alternatives Considered

1. Keep self-registration enabled with Captcha. Rejected because it still allows unauthorized users to register accounts on the private system.
2. Require email confirmation for self-registration. Rejected because it does not prevent registration of unwanted users if they possess a valid email address.

## Consequences

Positive:

- Prevents unauthorized users from registering accounts.
- Restricts account creation entirely to administrator control, improving overall system security and data privacy.
- Mitigates spam and resource overuse.

Tradeoffs:

- Administrators must manually create accounts for all new team members, adding a small operational step for user onboarding.

## Follow-Up

- Document the manual user creation process if necessary.
