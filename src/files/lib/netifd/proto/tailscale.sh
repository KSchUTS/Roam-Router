#!/bin/sh
# netifd protocol "tailscale": this router as a device in the owner's Tailscale network.
#
# Runs /usr/libexec/roam/tailscale run, which starts tailscaled, signs in (the VPN page
# shows the sign-in link) or uses a one-time auth key, brings Tailscale up with the
# settings below and reports its device (tailscale0) to netifd. The firewall then treats
# it like the other VPNs (zone "wan", or "vpn" while the kill switch is on).
#
#   config interface 'tailscale'
#       option proto 'tailscale'
#       option client_name 'roam'          # this router's name in Tailscale
#       option exit_node '100.x.y.z'       # optional: send all Internet traffic through it
#
# Tailscale keeps its identity in /etc/tailscale (kept across updates).

[ -n "$INCLUDE_ONLY" ] || {
	. /lib/functions.sh
	. ../netifd-proto.sh
	init_proto "$@"
}

proto_tailscale_init_config() {
	no_device=1
	available=1
	proto_config_add_string "client_name"
	proto_config_add_string "exit_node"
}

proto_tailscale_setup() {
	local config="$1"
	local client_name exit_node
	json_get_vars client_name exit_node
	proto_run_command "$config" /usr/libexec/roam/tailscale run "$config" "$client_name" "$exit_node"
}

proto_tailscale_teardown() {
	local config="$1"
	proto_kill_command "$config"
	/usr/libexec/roam/tailscale down
}

[ -n "$INCLUDE_ONLY" ] || add_protocol tailscale
