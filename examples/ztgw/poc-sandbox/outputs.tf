output "vpc_self_link" {
  description = "Self-link of the VPC this example created."
  value       = google_compute_network.vpc.self_link
}

output "subnet_self_link" {
  description = "Self-link of the subnet this example created."
  value       = google_compute_subnetwork.subnet.self_link
}

output "bastion_instance" {
  description = "Compute instance name of the bastion (no public IP; reach via IAP)."
  value       = google_compute_instance.bastion.name
}

output "workload_instance" {
  description = "Compute instance name of the workload VM (no public IP; reach via bastion)."
  value       = google_compute_instance.workload.name
}

output "workload_internal_ip" {
  description = "Internal IP of the workload VM. Use from the bastion to SSH into it."
  value       = google_compute_instance.workload.network_interface[0].network_ip
}

output "bastion_ssh_command" {
  description = "gcloud command to SSH into the bastion via IAP TCP forwarding (supports OS Login)."
  value       = "gcloud compute ssh ${google_compute_instance.bastion.name} --project=${var.project_id} --zone=${var.zone} --tunnel-through-iap"
}

output "workload_ssh_command" {
  description = "gcloud command to SSH directly into the workload VM via IAP TCP forwarding (supports OS Login)."
  value       = "gcloud compute ssh ${google_compute_instance.workload.name} --project=${var.project_id} --zone=${var.zone} --tunnel-through-iap"
}

output "workload_ssh_via_bastion_command" {
  description = "From the bastion, run this to SSH into the workload internal IP."
  value       = "ssh ${google_compute_instance.workload.network_interface[0].network_ip}"
}

output "endpoint_group_id" {
  description = "Full resource ID of the Intercept Endpoint Group created by the NSI modules."
  value       = module.nsi_consumer.endpoint_group_id
}

output "endpoint_group_vpc_association_ids" {
  description = "IEG-to-VPC association IDs, keyed by vpcs map key."
  value       = module.nsi_consumer.endpoint_group_vpc_association_ids
}

output "security_profile_id" {
  description = "Full resource ID of the custom-intercept security profile."
  value       = module.nsi_consumer.security_profile_id
}

output "security_profile_group_id" {
  description = "Full resource ID of the security profile group referenced by firewall rules."
  value       = module.nsi_consumer.security_profile_group_id
}

output "firewall_policy_ids" {
  description = "Firewall policy IDs keyed by vpcs map key."
  value       = module.nsi_consumer.firewall_policy_ids
}

output "firewall_policy_rule_ids" {
  description = "Firewall policy rule IDs, nested by vpc key -> rule key."
  value       = module.nsi_consumer.firewall_policy_rule_ids
}

output "verify_egress_via_curl" {
  description = "Run this on the workload VM to prove egress interception is active. Expect the response's IP or headers to reflect the Zscaler intercept path when the IDG is live."
  value       = "curl -s https://ifconfig.me && echo"
}
