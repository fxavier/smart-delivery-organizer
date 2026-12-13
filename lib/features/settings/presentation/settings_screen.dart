import 'package:flutter/material.dart';

import '../../../app/router.dart';

/// Privacy information and data management entry point.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.version = '0.1.0'});

  /// Shown at the bottom; keep in sync with pubspec until package info exists.
  final String version;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Definições')),
      body: ListView(
        children: [
          const ListTile(title: Text('Privacidade'), dense: true),
          const ListTile(
            leading: Icon(Icons.wifi_off),
            title: Text('Funciona sem internet'),
            subtitle: Text(
              'Todos os dados ficam apenas neste telemóvel. Nada é enviado '
              'para servidores.',
            ),
          ),
          const ListTile(
            leading: Icon(Icons.photo_camera_outlined),
            title: Text('Fotografias das etiquetas'),
            subtitle: Text(
              'As imagens são lidas no telemóvel e apagadas logo após a '
              'leitura do texto (OCR).',
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.delete_sweep_outlined),
            title: const Text('Apagar dados'),
            subtitle: const Text(
              'Apague um lote para remover todas as suas encomendas.',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.pushNamed(context, Routes.batches),
          ),
          const Divider(),
          const ListTile(
            leading: Icon(Icons.map_outlined),
            title: Text('Posição das ruas (distrito de Coimbra)'),
            subtitle: Text(
              'Usada para ordenar as ruas por proximidade, sem internet. '
              'Dados © OpenStreetMap contributors, licença ODbL.',
            ),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Smart Delivery Organizer · versão $version',
              style: text.bodySmall,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
