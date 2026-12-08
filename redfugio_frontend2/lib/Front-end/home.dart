import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:redfugio_frontend2/features/authentication/providers/auth_provider.dart';

import 'listado.dart';

class Home extends StatelessWidget {
  const Home({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final token = auth.token;
    if (token == null) return const SizedBox.shrink();
    return Listado(
      key: ValueKey(auth.userActual?.id),
      token: token,
      cerrarSesion: auth.logout,
    );
  }
}
