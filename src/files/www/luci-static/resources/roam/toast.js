'use strict';
'require baseclass';
'require dom';
'require ui';

/* Roam's look for LuCI's notifications. LuCI puts them above the page content, where they
   are out of sight once the page is scrolled and push everything down. Here they are cards
   in the top right corner (at the bottom on phones), above dialogs too. Loaded by menu-roam.js,
   so every page with the Roam theme has them, Advanced Settings included: LuCI's own code
   calls UI.prototype.addNotification, which is replaced here.

   "info" and "success" messages close by themselves; the time stops while the pointer or
   the keyboard is on them, or the browser tab is in the background. Everything else stays
   until closed: warnings, errors, messages of no type (LuCI uses those for errors too) and
   messages with something to click, copy or read closely. */

const ICONS = {
	info: 'M12 22a10 10 0 1 0 0-20 10 10 0 0 0 0 20zM12 16v-4M12 8h.01',
	success: 'M12 22a10 10 0 1 0 0-20 10 10 0 0 0 0 20zM8 12l3 3 5-6',
	warning: 'M10.3 3.9L1.8 18a2 2 0 0 0 1.7 3h17a2 2 0 0 0 1.7-3L13.7 3.9a2 2 0 0 0-3.4 0zM12 9v4M12 17h.01',
	danger: 'M12 22a10 10 0 1 0 0-20 10 10 0 0 0 0 20zM12 8v4M12 16h.01',
	close: 'M18 6L6 18M6 6l12 12'
};
const KEEP = 'a, button, input, select, textarea, pre, progress';
const TICK = 250;

function icon(name, size) {
	const svg = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
	Object.entries({ 'viewBox': '0 0 24 24', 'width': size, 'height': size, 'fill': 'none', 'stroke': 'currentColor',
		'stroke-width': 2, 'stroke-linecap': 'round', 'stroke-linejoin': 'round', 'aria-hidden': 'true' })
		.forEach(([ k, v ]) => svg.setAttribute(k, v));
	const p = document.createElementNS('http://www.w3.org/2000/svg', 'path');
	p.setAttribute('d', ICONS[name]);
	svg.appendChild(p);
	return svg;
}

function kind(classes) {
	if (classes.includes('danger') || classes.includes('error')) return 'danger';
	return [ 'warning', 'success', 'info' ].find((k) => classes.includes(k)) || 'notice';
}

function stack() {
	let box = document.getElementById('roam-toasts');
	if (!box)
		box = document.body.appendChild(E('div', { 'id': 'roam-toasts', 'role': 'region', 'aria-label': _('Notifications') }));
	return box;
}

function close(node) {
	if (!node.parentNode || node.classList.contains('closing')) return;
	node.classList.add('closing');
	window.setTimeout(() => node.remove(), 200);
}

/* Close after ms of being visible and left alone. */
function closeLater(node, ms) {
	const timer = window.setInterval(() => {
		if (!node.isConnected) return window.clearInterval(timer);
		if (document.hidden || node.matches(':hover, :focus-within')) return;
		if ((ms -= TICK) > 0) return;
		window.clearInterval(timer);
		close(node);
	}, TICK);
}

function show(title, children, timeout, classes) {
	const type = kind(classes), box = stack();
	const body = E('div', { 'class': 'roam-toast-body' });
	if (title != null) body.appendChild(E('h4', {}, title));
	const content = body.appendChild(E('div'));
	dom.append(content, children);

	/* "alert-message" stays: LuCI pages look for it. */
	const node = E('div', { 'class': 'alert-message roam-toast', 'role': (type == 'danger' || type == 'warning') ? 'alert' : 'status' }, [
		E('span', { 'class': 'roam-toast-ico' }, [ icon(type == 'notice' ? 'info' : type, 20) ]),
		body,
		E('button', { 'class': 'roam-toast-x', 'type': 'button', 'aria-label': _('Dismiss'), 'title': _('Dismiss'), 'click': () => close(node) }, [ icon('close', 16) ])
	]);
	node.classList.add(type, ...classes.filter((c) => c));

	/* The same message again replaces the one on screen (pressing Save twice). */
	Array.from(box.children).forEach((n) => {
		if (n.className == node.className && n.textContent == node.textContent) n.remove();
	});
	box.prepend(node);

	if (typeof(timeout) == 'number' && timeout > 0)
		closeLater(node, timeout);
	else if ((type == 'info' || type == 'success') && !content.querySelector(KEEP))
		closeLater(node, Math.min(20000, Math.max(6000, 3000 + 70 * content.textContent.length)));

	return node;
}

return baseclass.extend({
	__init__() {
		const proto = Object.getPrototypeOf(ui);
		proto.addNotification = (title, children, ...classes) => show(title, children, 0, classes);
		proto.addTimeLimitedNotification = (title, children, timeout, ...classes) => show(title, children, timeout, classes);
	}
});
