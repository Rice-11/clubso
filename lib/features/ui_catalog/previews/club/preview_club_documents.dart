/// Preview: Club Documents — static replica.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewClubDocuments extends StatelessWidget {
  const PreviewClubDocuments({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Preview: Club Documents')),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: AppColors.brand,
        child: const Icon(Icons.upload_file, color: AppColors.black),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          _DocTile(
            name: 'Constitution.pdf',
            size: '1.2 MB',
            date: '12 Jan 2024',
            icon: Icons.picture_as_pdf,
          ),
          _DocTile(
            name: 'Meeting Minutes — Feb 2024.docx',
            size: '340 KB',
            date: '28 Feb 2024',
            icon: Icons.description,
          ),
          _DocTile(
            name: 'Budget Proposal 2024.xlsx',
            size: '480 KB',
            date: '5 Mar 2024',
            icon: Icons.table_chart,
          ),
          _DocTile(
            name: 'Event Photos.zip',
            size: '15.3 MB',
            date: '10 Mar 2024',
            icon: Icons.folder_zip,
          ),
        ],
      ),
    );
  }
}

class _DocTile extends StatelessWidget {
  const _DocTile({
    required this.name,
    required this.size,
    required this.date,
    required this.icon,
  });
  final String name, size, date;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: AppColors.brandLight,
        child: Icon(icon, color: AppColors.brandDark, size: 20),
      ),
      title: Text(
        name,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '$size · $date',
        style: const TextStyle(fontSize: 11, color: AppColors.greyDark),
      ),
      trailing: IconButton(
        icon: const Icon(Icons.download, size: 20, color: AppColors.greyDark),
        onPressed: () {},
      ),
    );
  }
}
