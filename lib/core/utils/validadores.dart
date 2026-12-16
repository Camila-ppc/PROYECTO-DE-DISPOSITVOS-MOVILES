String? validarNombre(String? valor) =>
    (valor ?? '').trim().length < 3 ? 'Escribí tu nombre.' : null;

/// Celular (7 u 8 dígitos) o correo.
String? validarContacto(String? valor) {
  final t = (valor ?? '').trim();
  final celular = RegExp(r'^\d{7,8}$').hasMatch(t);
  final correo = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t);
  return celular || correo ? null : 'Escribí un celular o un correo válido.';
}
