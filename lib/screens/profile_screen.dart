import 'package:flutter/material.dart';
import 'package:mobile8/api/api_service.dart';
import 'package:mobile8/models/user_profile.dart';

/// Halaman ubah profil -> PUT /api/me.
/// Mengembalikan UserProfile terbaru lewat Navigator.pop jika berhasil.
class ProfileScreen extends StatefulWidget {
  final UserProfile profile;

  const ProfileScreen({super.key, required this.profile});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.name);
  late final _nim = TextEditingController(text: widget.profile.nim);
  String? _selectedProdi;
  late final Future<List<String>> _prodiFuture;
  late final _angkatan =
      TextEditingController(text: widget.profile.angkatan?.toString());
  late final _phone = TextEditingController(text: widget.profile.phone);

  bool _saving = false;
  String? _error;
  Map<String, String> _serverErrors = {};

  @override
  void initState() {
    super.initState();
    _selectedProdi = widget.profile.prodi;
    _prodiFuture = ApiService.getProdiList();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
      _serverErrors = {};
    });

    try {
      final updated = await ApiService.updateProfile(
        name: _name.text.trim(),
        nim: _nim.text.trim(),
        prodi: _selectedProdi ?? '',
        angkatan: int.tryParse(_angkatan.text.trim()),
        phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil tersimpan')),
      );
      Navigator.pop(context, updated);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _serverErrors = e.fieldErrors;
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    for (final controller in [_name, _nim, _angkatan, _phone]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _required(String? value) =>
      (value == null || value.trim().isEmpty) ? 'Wajib diisi' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil Saya')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              widget.profile.email,
              style: const TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (_error != null) ...[
              Text(_error!, style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 12),
            ],
            TextFormField(
              controller: _name,
              decoration: InputDecoration(
                labelText: 'Nama lengkap',
                border: const OutlineInputBorder(),
                errorText: _serverErrors['name'],
              ),
              validator: _required,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nim,
              decoration: InputDecoration(
                labelText: 'NIM',
                border: const OutlineInputBorder(),
                errorText: _serverErrors['nim'],
              ),
              validator: _required,
            ),
            const SizedBox(height: 12),
            FutureBuilder<List<String>>(
              future: _prodiFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LinearProgressIndicator();
                }
                if (snapshot.hasError) {
                  return Text(
                    'Gagal memuat daftar prodi: ${snapshot.error}',
                    style: const TextStyle(color: Colors.red),
                  );
                }

                final items = List<String>.from(snapshot.data ?? []);
                // Profil lama mungkin berisi prodi di luar daftar tetap.
                // Tampilkan dulu agar dropdown tidak error; backend akan
                // menolaknya saat disimpan sampai user memilih prodi valid.
                if (_selectedProdi != null &&
                    _selectedProdi!.isNotEmpty &&
                    !items.contains(_selectedProdi)) {
                  items.insert(0, _selectedProdi!);
                }

                return DropdownButtonFormField<String>(
                  initialValue: _selectedProdi,
                  decoration: InputDecoration(
                    labelText: 'Program Studi',
                    border: const OutlineInputBorder(),
                    errorText: _serverErrors['prodi'],
                  ),
                  items: items
                      .map(
                        (prodi) => DropdownMenuItem<String>(
                          value: prodi,
                          child: Text(prodi),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    setState(() => _selectedProdi = value);
                  },
                  validator: _required,
                );
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _angkatan,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Angkatan (contoh: 2024)',
                border: const OutlineInputBorder(),
                errorText: _serverErrors['angkatan'],
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'No. HP',
                border: const OutlineInputBorder(),
                errorText: _serverErrors['phone'],
              ),
            ),
            const SizedBox(height: 24),
            _saving
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.save),
                    label: const Text('Simpan'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}
