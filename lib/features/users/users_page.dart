import 'package:flutter/material.dart';
import 'package:ideal_store/utils/extensions.dart';

class UsersPage extends StatefulWidget {
  const UsersPage({super.key});

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Users'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_reaction),
            onPressed: () {
              // navigator.toDialog(AddUserDialog());
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          spacing: 8,
          children: [
            Column(
              spacing: 8,
              children: [
                'products'.text(textScaleFactor: 2),
                // FButton(
                //   onPress: switch (products.toList()) {
                //     [] => null,
                //     [...] => onAllProductsRemoved,
                //   },
                //   child: 'delete all products'.text(),
                // ),
                'customers'.text(textScaleFactor: 2),
                // FButton(
                //   onPress: switch (users.toList()) {
                //     [] => null,
                //     [...] => onAllUsersRemoved,
                //   },
                //   child: 'delete all users'.text(),
                // ),
              ],
            ),
            // Expanded(
            //   child: switch (users.isEmpty) {
            //     true =>
            //       'Users are not available'.text(textScaleFactor: 2.3).pad(),
            //     false => ListView(
            //         children: [
            //           // for (final user in users) UserTile(user),
            //         ],
            //         physics: const BouncingScrollPhysics(),
            //       ),
            //   },
            // ),
          ],
        ),
      ),
    );
  }
}
