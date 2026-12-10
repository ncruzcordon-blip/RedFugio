import 'package:flutter/material.dart';

import 'categoria_recurso.dart';

typedef FiltroRecursos = ({Set<String> categorias, bool abiertoAhora});

class FiltroNecesidad extends StatefulWidget {
  const FiltroNecesidad({
    super.key,
    required this.inicial,
    required this.cargarCategorias,
  });

  final FiltroRecursos inicial;
  final Future<List<String>> Function() cargarCategorias;

  @override
  State<FiltroNecesidad> createState() => _FiltroNecesidadState();
}

class _FiltroNecesidadState extends State<FiltroNecesidad> {
  late final Set<String> _seleccionadas = {...widget.inicial.categorias};
  late bool _abiertoAhora = widget.inicial.abiertoAhora;
  late Future<List<String>> _categorias = widget.cargarCategorias();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Filtrar por necesidad',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          FutureBuilder<List<String>>(
            future: _categorias,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LinearProgressIndicator(color: colorRecursos);
              }

//SIN CATEGORIAS
              if (snapshot.hasError) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('No se pudieron cargar las categorías.'),
                  trailing: IconButton(
                    tooltip: 'Reintentar categorías',
                    onPressed: () {
                      setState(() => _categorias = widget.cargarCategorias());
                    },
                    icon: const Icon(Icons.refresh),
                  ),
                );
              }
              final categorias = snapshot.requireData;
              if (categorias.isEmpty) {
                return const Text('No hay categorías disponibles.');
              }
              return Wrap(
                spacing: 8,
                children: [
                  for (final nombre in categorias) _chipCategoria(nombre),
                ],
              );
            },
          ),
          const Divider(height: 24),

//ELEGIR SOLO ABIERTOS
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Abierto ahora'),
            value: _abiertoAhora,
            activeThumbColor: Colors.white,
            activeTrackColor: colorRecursos,
            onChanged: (valor) => setState(() => _abiertoAhora = valor),
          ),
          const SizedBox(height: 8),

//LIMPIAR FILTROS
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() {
                    _seleccionadas.clear();
                    _abiertoAhora = false;
                  }),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colorRecursos,
                    side: const BorderSide(color: colorRecursos),
                    minimumSize: const Size(0, 48),
                  ),
                  child: const Text('Limpiar'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop<FiltroRecursos>(context, (
                    categorias: Set.unmodifiable(_seleccionadas),
                    abiertoAhora: _abiertoAhora,
                  )),
                  style: FilledButton.styleFrom(
                    backgroundColor: colorRecursos,
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: const Text(
                    'Aplicar filtros',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

//MOSTRAR CATEGORIAS DISPONIBLES
  Widget _chipCategoria(String nombre) {
    final clave = claveCategoria(nombre);
    final seleccionada = _seleccionadas.contains(clave);
    final estilo = estiloCategoria(nombre);
    return FilterChip(
      label: Text(nombre),
      labelStyle: TextStyle(
        color: seleccionada ? Colors.white : const Color(0xFF334155),
      ),
      avatar: Icon(
        seleccionada ? Icons.check_rounded : estilo.icono,
        color: seleccionada ? Colors.white : estilo.color,
        size: 17,
      ),
      showCheckmark: false,
      selectedColor: colorRecursos,
      backgroundColor: const Color(0xFFF4F6F8),
      side: BorderSide(
        color: seleccionada ? colorRecursos : const Color(0xFFDFE5EB),
      ),
      shape: const StadiumBorder(),
      selected: seleccionada,
      onSelected: (valor) => setState(() {
        if (valor) {
          _seleccionadas.add(clave);
        } else {
          _seleccionadas.remove(clave);
        }
      }),
    );
  }
}
