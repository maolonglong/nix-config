# Repository guidelines

Keep host-specific settings in `hosts/` and shared work settings in
`hosts/common/work/`. Use explicit imports. Verify changed options against
the sources pinned in `flake.lock`. Format Nix with `just fmt`.

## Verification

- Host changes: run `just eval <target>` for each affected target.
- Shared Nix or flake changes: run `just c`.
- Run `just b <target>` for checks that need built files. Report any runtime behavior still unverified.
- Documentation only: check the diff and changed paths or commands.
- If `mysecrets` is unavailable, run `just lint` and report skipped checks. Keep the locked inputs intact.

Leave activation and lockfile updates to the user unless explicitly requested.

## Secrets

Store credentials as agenix `.age` files in `nix-secrets`. Confirm recipients
when changing encrypted files. Inspect declarations and metadata only.
Never read decrypted secrets or Nix `!include` targets.
