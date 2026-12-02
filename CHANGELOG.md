# Changelog

## Unreleased

### Added

- Optional NSI `consumer_service_account_emails` (`list(string)`, default `[]`) with validated emails
  and one additive project-scoped intercept external-user IAM membership per distinct account.
- Optional NSI `labels` (`map(string)`, default `{}`) on gateway instance templates/VMs and intercept
  deployment groups/deployments, independently of required network tags.
- Optional NSI `enable_iap_ssh_restriction` (default `false`) with the IPv4 IAP SSH allow/other-source
  deny rule pair on new or existing management VPCs, targeting the existing `checkpoint-gateway`
  network tag. The policy applies to all VMs with that tag in the selected management VPC.
- Optional NSI `enable_health_check_logging` (default `false`), forwarded to the existing load-balancer
  helper. Health probes continue running when logging is disabled.
- Optional NSI `enable_cloud_platform_scope` (default `false`), adding the `cloud-platform` OAuth
  scope for gateway software that needs it. CFWaaS callers explicitly enable this option.
- Optional NSI `use_sensitive_password_generator` (default `false`), selecting a separate
  `random_password` resource when password generation is enabled. New CFWaaS deployments enable it.

### Compatibility

- All-zones NSI interception selects only zones with status `UP`; explicit-zone validation
  continues checking regional membership independently of zone status.
- Existing IaaS password generation and resource addresses remain unchanged by default.
  Opting an existing deployment into the sensitive generator requires the documented migration
  to retain its password; unchanged IaaS upgrades need no password-state migration.
- Gateway VMs retain their default Compute identity and existing OAuth scopes when the new
  scope option is omitted. Enabling it changes the immutable instance template and requires a
  separately controlled gateway rollout; runtime IAM grants are managed independently.
- Gateway instance templates use unique generated names and are created before the previous
  template is deleted, allowing the existing managed instance group (MIG) to switch templates.
  Existing fixed-name templates are retained on unchanged upgrades by ignoring only name_prefix changes.
- Existing NSI resource addresses, MIG and gateway base names, and optional-feature defaults are
  retained. Running gateways receive template changes through a separately controlled rollout.
- `post_install_script_paths` accepts bootstrap files prepared before Terraform starts.
