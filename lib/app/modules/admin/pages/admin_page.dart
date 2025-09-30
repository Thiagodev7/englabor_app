import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Painel de Administração'),
      ),
      body: ListView(
        children: [
          Text('Thiago'),
          ListTile(
            leading: const Icon(Icons.people),
            title: const Text('Usuários'),
            onTap: () => Modular.to.pushNamed('/admin/usuarios'),
          ),
          // futura opção: ListTile(icon: Icon(Icons.settings), title: Text('Configurações'), …)
        ],
      ),
    );
  }
}