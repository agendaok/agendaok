
import 'package:flutter/material.dart';

import '../data/legal_documents.dart';
import 'terms_screen.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const LegalDocumentScreen(
      document: LegalDocuments.privacy,
    );
  }
}
