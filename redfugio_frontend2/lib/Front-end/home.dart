import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:redfugio_frontend2/features/authentication/providers/auth_provider.dart';

import 'Usuario/categoria_recurso.dart';
import 'Usuario/listado.dart';
import 'Usuario/resource_map.dart';

// Pantalla principal del usuario: dos pestañas abajo, "Mapa" (la primera)
// y "Lista".
class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int _pestana = 0; // 0 = Mapa, 1 = Lista

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final token = auth.token;
    if (token == null) return const SizedBox.shrink();

    return Scaffold(
      // IndexedStack mantiene las dos pantallas vivas y enseña solo una,
      // así no se vuelven a cargar los datos cada vez que cambias de pestaña.
      body: IndexedStack(
        index: _pestana,
        children: [
          MapaRecursos(
            key: ValueKey('mapa-${auth.userActual?.id}'),
            token: token,
            cerrarSesion: auth.logout,
          ),
          Listado(
            key: ValueKey('lista-${auth.userActual?.id}'),
            token: token,
            cerrarSesion: auth.logout,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _pestana,
        onDestinationSelected: (indice) => setState(() => _pestana = indice),
        backgroundColor: Colors.white,
        indicatorColor: colorRecursos.withValues(alpha: 0.15),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map, color: colorRecursos),
            label: 'Mapa',
          ),
          NavigationDestination(
            icon: Icon(Icons.list_alt_outlined),
            selectedIcon: Icon(Icons.list_alt, color: colorRecursos),
            label: 'Lista',
          ),
        ],
      ),
    );
  }
}
