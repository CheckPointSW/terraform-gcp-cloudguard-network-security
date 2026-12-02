# Optional migration to sensitive generated passwords

**Unchanged IaaS upgrades need no password migration.** Keep the new
`use_sensitive_password_generator` option at its default `false` to retain the
existing `random_string.generated_password` resource and its current value.

New deployments can set both `generate_password = true` and
`use_sensitive_password_generator = true` immediately. If `generate_password` is
false, the new option creates no sensitive generator.

Use the procedure below only to opt an existing deployment with a generated
password into the sensitive generator **without rotating its active password**.
The Random provider cannot move state directly from `random_string` to
`random_password`; the existing value must be imported. Do not combine this with
image, scope, label or other template changes.

The examples use the README's `module.nsi_producer` module call. Adjust every
address to the existing deployment. For the CFWaaS caller, replace
`module.nsi_producer` with `module.fwaas_deployment`. This does not migrate an old
CFWaaS module layout or authorize a gateway rollout.

1. Back up state securely, stop concurrent Terraform runs, and select the correct
   deployment root and workspace. Update the module code and run `terraform init`.
2. Set `use_sensitive_password_generator = true` in the module call, retaining
   `generate_password = true`. Do not run a full apply yet.
3. Obtain the active password through your approved secret-handling workflow and
   supply it through the current process's `TF_VAR_legacy_gateway_password`
   environment variable. Do not put the value in configuration, command arguments,
   shell history or shared logs. Temporarily add this to the deployment root:

   ```hcl
   variable "legacy_gateway_password" {
     type      = string
     sensitive = true
   }

   import {
     to = module.nsi_producer.module.network-security-integration.random_password.sensitive_generated_password[0]
     id = var.legacy_gateway_password
   }
   ```

4. Import only the new local password resource. **Terraform can print the import
   ID even when the input variable is sensitive.** Disable shell tracing and log
   capture and suppress both output streams:

   ```sh
   terraform apply -input=false -auto-approve \
     -target='module.nsi_producer.module.network-security-integration.random_password.sensitive_generated_password[0]' \
     >/dev/null 2>&1
   ```

   Check the exit status. If it fails, stop and investigate securely; do not remove
   the original state entry or repeat with output enabled in shared logs.
5. After a successful import, remove the non-sensitive copy of the active password
   from state, then recreate only that local, now-unused generator. The original
   resource remains configured to preserve IaaS compatibility; leaving its old value
   in state would retain an unredacted copy of the active password.

   ```sh
   terraform state rm module.nsi_producer.module.network-security-integration.random_string.generated_password
   terraform apply -input=false -auto-approve \
     -target=module.nsi_producer.module.network-security-integration.random_string.generated_password \
     >/dev/null 2>&1
   ```

   Check each operation's exit status before continuing. These targeted operations
   manage local Random resources, not gateway VMs. They are limited to this migration.
6. Remove the temporary import and variable blocks and unset
   `TF_VAR_legacy_gateway_password`. Run a full plan and verify that the active
   password value and template name are retained, no template replacement is planned,
   and the MIG is unchanged. A one-time update that only marks the existing metadata
   sensitive can still appear; this is not a literal zero-change migration plan.
   Review any other changes separately before applying.

The sensitive generator ignores `special` changes because imports set it to true;
new generated passwords remain 12 alphanumeric characters. Sensitive marking hides
normal output, but state and saved plans still contain the password. Protect them,
including historical copies that retain the previous non-sensitive representation.
An intentional password rotation requires a separately controlled gateway rollout.
