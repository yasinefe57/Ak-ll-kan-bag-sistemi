import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../models/family_network_models.dart';
import '../services/family_network_service.dart';

const _bloodGroups = ['0-', '0+', 'A-', 'A+', 'B-', 'B+', 'AB-', 'AB+'];

/// Sağlık Dosyam altında lazy-loaded "Aile & Yakın Çevre Kan Ağı" sekmesi.
class FamilyNetworkTab extends ConsumerStatefulWidget {
  const FamilyNetworkTab({super.key});

  @override
  ConsumerState<FamilyNetworkTab> createState() => _FamilyNetworkTabState();
}

class _FamilyNetworkTabState extends ConsumerState<FamilyNetworkTab> {
  final _nameCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _locationCtrl = TextEditingController(
    text: 'Çankaya / Ankara (Mevcut Konum)',
  );
  FamilyRelation _selectedRelation = FamilyRelation.parent;
  String _selectedBloodGroup = '0-';
  String _emergencyBloodGroup = '0-';
  bool _kvkkConsent = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _noteCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  void _addMember() {
    final ok = ref.read(familyNetworkProvider.notifier).addMember(
          fullName: _nameCtrl.text,
          relation: _selectedRelation,
          bloodGroup: _selectedBloodGroup,
          medicalNote: _noteCtrl.text,
          kvkkConsentGranted: _kvkkConsent,
        );
    if (ok) {
      _nameCtrl.clear();
      _noteCtrl.clear();
      setState(() => _kvkkConsent = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aile / yakın çevre üyesi KVKK onayı ile eklendi.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final members = ref.watch(
      familyNetworkProvider.select((s) => s.members),
    );
    final broadcasts = ref.watch(
      familyNetworkProvider.select((s) => s.broadcasts),
    );
    final lastError = ref.watch(
      familyNetworkProvider.select((s) => s.lastError),
    );

    return Column(
      key: const Key('family_network_tab'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Tek Tıkla Tüm Aile Ağına Acil Konum + Kan Çağrısı Kartı
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF6B0B1D), Color(0xFF2B040C)],
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Aile & Yakın Çevre Acil Kan Çağrısı',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Acil durumda KVKK onaylı tüm aile ağınıza tek tıkla konum ve kan ihtiyacı bildirimi gönderin.',
                style: TextStyle(
                  color: Color(0xFFFFD5DC),
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _emergencyBloodGroup,
                      dropdownColor: const Color(0xFF4A0B16),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Gereken Kan',
                        labelStyle: TextStyle(color: Color(0xFFFFD5DC)),
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: Color(0x66FFFFFF)),
                        ),
                      ),
                      items: [
                        for (final g in _bloodGroups)
                          DropdownMenuItem(value: g, child: Text(g)),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _emergencyBloodGroup = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _locationCtrl,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: const InputDecoration(
                        labelText: 'Konum Özeti',
                        labelStyle: TextStyle(color: Color(0xFFFFD5DC)),
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: Color(0x66FFFFFF)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  key: const Key('family_emergency_broadcast_btn'),
                  onPressed: () => ref
                      .read(familyNetworkProvider.notifier)
                      .sendEmergencyAlertToNetwork(
                        bloodGroupNeeded: _emergencyBloodGroup,
                        locationSummary: _locationCtrl.text,
                      ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppTheme.primaryRed,
                    minimumSize: const Size(48, 48),
                  ),
                  icon: const Icon(Icons.emergency_share_outlined),
                  label: const Text('Tüm Aile Ağına Acil Çağrı Gönder'),
                ),
              ),
            ],
          ),
        ),
        if (lastError != null) ...[
          const SizedBox(height: 10),
          Container(
            key: const Key('family_network_error_banner'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFDECEE),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.primaryRed),
            ),
            child: Text(
              lastError,
              style: const TextStyle(
                color: AppTheme.primaryRedDark,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
        if (broadcasts.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            key: const Key('family_broadcast_status_card'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF3),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF86EFAC)),
            ),
            child: Text(
              'Son Çağrı: ${broadcasts.first.statusLabel} • Konum: ${broadcasts.first.locationSummary}',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppTheme.darkNavy,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        // Yeni Aile Bireyi Ekleme Kartı
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Aile / Yakın Çevre Üyesi Ekle',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const Key('family_member_name_field'),
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Ad Soyad',
                    prefixIcon: Icon(Icons.person_add_alt_1_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<FamilyRelation>(
                        value: _selectedRelation,
                        decoration: const InputDecoration(
                          labelText: 'Yakınlık',
                        ),
                        items: [
                          for (final rel in FamilyRelation.values)
                            DropdownMenuItem(
                              value: rel,
                              child: Text(rel.label),
                            ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedRelation = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedBloodGroup,
                        decoration: const InputDecoration(
                          labelText: 'Kan Grubu',
                        ),
                        items: [
                          for (final g in _bloodGroups)
                            DropdownMenuItem(value: g, child: Text(g)),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => _selectedBloodGroup = v);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const Key('family_member_note_field'),
                  controller: _noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Kronik Durum / Alerji Notu',
                    prefixIcon: Icon(Icons.medical_information_outlined),
                  ),
                ),
                const SizedBox(height: 6),
                CheckboxListTile(
                  key: const Key('family_kvkk_checkbox'),
                  contentPadding: EdgeInsets.zero,
                  value: _kvkkConsent,
                  activeColor: AppTheme.primaryRed,
                  title: const Text(
                    'KVKK kapsamında aile bireyinin açık rızası alınmıştır.',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                  onChanged: (v) => setState(() => _kvkkConsent = v ?? false),
                ),
                const SizedBox(height: 6),
                FilledButton.icon(
                  key: const Key('family_add_member_btn'),
                  onPressed: _addMember,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primaryRed,
                    minimumSize: const Size(48, 46),
                  ),
                  icon: const Icon(Icons.group_add_outlined),
                  label: const Text('Aile Ağına Ekle'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Kayıtlı Aile & Yakın Çevre (${members.length})',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 8),
        for (final m in members)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: const Color(0xFFFDECEE),
                child: Text(
                  m.bloodGroup,
                  style: const TextStyle(
                    color: AppTheme.primaryRed,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ),
              title: Text(
                '${m.fullName} (${m.relation.label})',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                'Not: ${m.medicalNote} • KVKK Onaylı',
                style: const TextStyle(fontSize: 12),
              ),
              trailing: IconButton(
                tooltip: 'Kaldır',
                onPressed: () =>
                    ref.read(familyNetworkProvider.notifier).removeMember(m.id),
                icon: const Icon(Icons.delete_outline, color: AppTheme.slateMuted),
              ),
            ),
          ),
      ],
    );
  }
}
