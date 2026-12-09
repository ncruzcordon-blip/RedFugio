import 'package:flutter/material.dart';

const colorRecursos = Color(0xFF10746E);

String claveCategoria(String nombre) => nombre.trim().toLowerCase();

({Color color, IconData icono}) estiloCategoria(String nombre) {
  final clave = claveCategoria(nombre);
  if (clave.startsWith('comida') || clave.startsWith('alimenta')) {
    return (color: const Color(0xFFFFD700), icono: Icons.restaurant);
  }
  if (clave.startsWith('alojamiento')) {
    return (color: const Color(0xFF1E88E5), icono: Icons.night_shelter);
  }
  if (clave.startsWith('higiene')) {
    return (color: const Color(0xFF4CAF50), icono: Icons.shower_outlined);
  }
  if (clave.startsWith('salud')) {
    return (
      color: const Color(0xFFE53935),
      icono: Icons.medical_services_outlined,
    );
  }
  if (clave.startsWith('documentaci') || clave.startsWith('orientaci')) {
    return (color: const Color(0xFF8E24AA), icono: Icons.description_outlined);
  }
  if (clave.startsWith('carga')) {
    return (color: const Color(0xFF607D8B), icono: Icons.battery_charging_full);
  }
  return (color: const Color(0xFF607D8B), icono: Icons.place_outlined);
}
