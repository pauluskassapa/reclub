import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../models/managed_community.dart';
import '../services/community_service.dart';

class ManageCommunityPage extends StatefulWidget {
  const ManageCommunityPage({super.key});

  @override
  State<ManageCommunityPage> createState() => _ManageCommunityPageState();
}

class _ManageCommunityPageState extends State<ManageCommunityPage> {
  final _service = CommunityService.instance;

  List<ManagedCommunity> _communities = [];
  List<ManagedCommunity> _myCommunities = [];
  bool _isLoading = true;
  bool _isSubmitting = false;

  String? get _userId => Supabase.instance.client.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _loadCommunities();
  }

  Future<void> _loadCommunities() async {
    setState(() => _isLoading = true);

    try {
      final results = await Future.wait([
        _service.fetchCommunities(),
        _service.fetchMyCommunities(),
      ]);

      if (!mounted) return;

      setState(() {
        _communities = results[0];
        _myCommunities = results[1];
      });
    } catch (error) {
      _showMessage('Gagal memuat komunitas: $error');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  bool _isMember(String communityId) {
    return _myCommunities.any(
      (community) => community.id == communityId,
    );
  }

  bool _isOwner(ManagedCommunity community) {
    return community.createdBy == _userId;
  }

  Future<void> _showCreateDialog() async {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    final locationController = TextEditingController();

    String category = 'Sepak bola';

    final categories = [
      'Sepak bola',
      'Futsal',
      'Basket',
      'Badminton',
      'Voli',
      'Lari',
      'Tenis',
      'Lainnya',
    ];

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Buat Komunitas'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Nama komunitas',
                        hintText: 'Contoh: Jakarta Futsal Club',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: category,
                      decoration: const InputDecoration(
                        labelText: 'Kategori olahraga',
                      ),
                      items: categories.map((item) {
                        return DropdownMenuItem(
                          value: item,
                          child: Text(item),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => category = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descriptionController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Deskripsi komunitas',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: locationController,
                      decoration: const InputDecoration(
                        labelText: 'Lokasi komunitas',
                        hintText: 'Contoh: Jakarta Selatan',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: _isSubmitting
                      ? null
                      : () async {
                          if (nameController.text.trim().isEmpty ||
                              descriptionController.text.trim().isEmpty ||
                              locationController.text.trim().isEmpty) {
                            return;
                          }

                          setState(() => _isSubmitting = true);

                          try {
                            await _service.createCommunity(
                              name: nameController.text,
                              category: category,
                              description: descriptionController.text,
                              location: locationController.text,
                            );

                            if (!mounted) return;

                            Navigator.pop(dialogContext);
                            await _loadCommunities();
                            _showMessage('Komunitas berhasil dibuat.');
                          } catch (error) {
                            if (!mounted) return;
                            _showMessage('Gagal membuat komunitas: $error');
                          } finally {
                            if (mounted) {
                              setState(() => _isSubmitting = false);
                            }
                          }
                        },
                  child: const Text('Buat'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    descriptionController.dispose();
    locationController.dispose();
  }

  Future<void> _joinCommunity(ManagedCommunity community) async {
    try {
      await _service.joinCommunity(community.id);
      await _loadCommunities();
      _showMessage('Berhasil bergabung dengan ${community.name}.');
    } catch (error) {
      _showMessage('Gagal bergabung: $error');
    }
  }

  Future<void> _leaveCommunity(ManagedCommunity community) async {
    if (_isOwner(community)) {
      _showMessage('Pemilik komunitas tidak dapat keluar melalui menu ini.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar Komunitas'),
        content: Text(
          'Apakah kamu yakin ingin keluar dari ${community.name}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _service.leaveCommunity(community.id);
      await _loadCommunities();
      _showMessage('Berhasil keluar dari komunitas.');
    } catch (error) {
      _showMessage('Gagal keluar dari komunitas: $error');
    }
  }

  Future<void> _showMembers(ManagedCommunity community) async {
    try {
      final members = await _service.fetchMembers(community.id);

      if (!mounted) return;

      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (sheetContext) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Anggota ${community.name}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (members.isEmpty)
                    const Text('Belum ada anggota komunitas.')
                  else
                    ...members.map((member) {
                      final memberId =
                          member['user_id']?.toString() ?? '';
                      final role =
                          member['role']?.toString() ?? 'member';
                      final isCurrentUser = memberId == _userId;
                      final canManage =
                          _isOwner(community) && !isCurrentUser;

                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const CircleAvatar(
                          child: Icon(Icons.person_outline),
                        ),
                        title: Text(
                          isCurrentUser ? 'Kamu' : 'Anggota',
                        ),
                        subtitle: Text(role),
                        trailing: canManage
                            ? PopupMenuButton<String>(
                                onSelected: (newRole) async {
                                  try {
                                    await _service.updateMemberRole(
                                      communityId: community.id,
                                      userId: memberId,
                                      role: newRole,
                                    );

                                    if (!mounted) return;

                                    Navigator.pop(sheetContext);
                                    _showMessage('Role anggota diperbarui.');
                                    await _showMembers(community);
                                  } catch (error) {
                                    _showMessage(
                                      'Gagal mengubah role: $error',
                                    );
                                  }
                                },
                                itemBuilder: (context) => [
                                  const PopupMenuItem(
                                    value: 'admin',
                                    child: Text('Jadikan Admin'),
                                  ),
                                  const PopupMenuItem(
                                    value: 'member',
                                    child: Text('Jadikan Member'),
                                  ),
                                ],
                              )
                            : null,
                      );
                    }),
                ],
              ),
            ),
          );
        },
      );
    } catch (error) {
      _showMessage('Gagal memuat anggota: $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildCommunityCard(ManagedCommunity community) {
    final isMember = _isMember(community.id);
    final isOwner = _isOwner(community);

    return Card(
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: AppColors.background,
                  child: Icon(
                    Icons.groups_outlined,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    community.name,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                if (isOwner)
                  const Chip(label: Text('Pemilik')),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              community.category,
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              community.description,
              style: const TextStyle(color: AppColors.text),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 17,
                  color: AppColors.mutedText,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    community.location,
                    style: const TextStyle(
                      color: AppColors.mutedText,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _showMembers(community),
                  icon: const Icon(Icons.people_outline),
                  label: const Text('Anggota'),
                ),
                if (!isMember)
                  FilledButton(
                    onPressed: () => _joinCommunity(community),
                    child: const Text('Gabung'),
                  )
                else if (!isOwner)
                  OutlinedButton(
                    onPressed: () => _leaveCommunity(community),
                    child: const Text('Keluar'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text(
          'Komunitas',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _loadCommunities,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateDialog,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Buat Komunitas'),
      ),
      body: _isLoading ? const Center(child: CircularProgressIndicator()) : RefreshIndicator(
              onRefresh: _loadCommunities,
              child: _communities.isEmpty ? 
              ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 140),
                        Icon(
                          Icons.groups_outlined,
                          size: 56,
                          color: AppColors.mutedText,
                        ),
                        SizedBox(height: 12),
                        Center(
                          child: Text('Belum ada komunitas.'),
                        ),
                      ],
                    ): 
                    ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                      children: [
                        const Text(
                          'Temukan komunitas olahraga dan bergabunglah '
                          'dengan anggota lainnya.',
                          style: TextStyle(
                            color: AppColors.mutedText,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ..._communities.map(_buildCommunityCard),
                      ],
                    ),
            ),
    );
  }
}