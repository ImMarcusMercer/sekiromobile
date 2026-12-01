class_name OnlineTransport
extends RefCounted

# Public certificates arrive through the authenticated backend's HTTPS response.
# Private keys are loaded only by the dedicated process from external files.
const VERSION := "enet-dtls-v1"
const MAX_CERTIFICATE_BYTES := 4096

static func valid_descriptor(endpoint: Dictionary) -> bool:
	if endpoint.get("transport") != VERSION: return false
	if not endpoint.get("tls_name") is String or not endpoint.get("tls_certificate") is String: return false
	var name: String = endpoint.tls_name
	var pem: String = endpoint.tls_certificate
	if name.length() > 253 or pem.length() > MAX_CERTIFICATE_BYTES: return false
	var pattern := RegEx.new()
	pattern.compile("^[a-z0-9](?:[a-z0-9.-]*[a-z0-9])?$")
	if pattern.search(name) == null or name.contains("..") or name.contains(".-") or name.contains("-."): return false
	return pem.begins_with("-----BEGIN CERTIFICATE-----\n") and pem.strip_edges().ends_with("-----END CERTIFICATE-----") and not pem.contains("PRIVATE KEY")

static func client_options(endpoint: Dictionary) -> TLSOptions:
	if not valid_descriptor(endpoint): return null
	var certificate := X509Certificate.new()
	if certificate.load_from_string(endpoint.tls_certificate) != OK: return null
	# Never use client_unsafe: hostname, trust chain and validity are mandatory.
	return TLSOptions.client(certificate)

static func server_configuration() -> Dictionary:
	var key_path := OS.get_environment("MB_DTLS_KEY_PATH")
	var certificate_path := OS.get_environment("MB_DTLS_CERT_PATH")
	if key_path.is_empty() or certificate_path.is_empty(): return {}
	if not FileAccess.file_exists(key_path) or not FileAccess.file_exists(certificate_path): return {}
	var file := FileAccess.open(certificate_path,FileAccess.READ)
	if file == null or file.get_length() > MAX_CERTIFICATE_BYTES: return {}
	var descriptor := {"transport":VERSION,"tls_name":OS.get_environment("MB_DTLS_NAME"),"tls_certificate":file.get_as_text().replace("\r\n","\n")}
	if not valid_descriptor(descriptor): return {}
	var key := CryptoKey.new()
	var certificate := X509Certificate.new()
	if key.load(key_path) != OK or key.is_public_only() or certificate.load_from_string(descriptor.tls_certificate) != OK: return {}
	return {"descriptor":descriptor,"options":TLSOptions.server(key,certificate)}
