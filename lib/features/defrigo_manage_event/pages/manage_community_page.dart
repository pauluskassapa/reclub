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
  final CommunityService _service = CommunityService.instance;

  List<ManagedCommunity> _communities = [];
  List<ManagedCommunity> _myCommunities = [];

  bool _isLoading = true;

  String? get _userId => Supabase.instance.client.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _loadCommunities();
  }

  Future<void> _loadCommunities() async {
    if (_userId == null) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _communities = [];
        _myCommunities = [];
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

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
      if (!mounted) return;
      _showMessage('Gagal memuat komunitas: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  bool _isOwner(ManagedCommunity community) {
    return community.createdBy == _userId;
  }

  bool _isMember(ManagedCommunity community) {
    return _isOwner(community) ||
        _myCommunities.any(
          (item) => item.id == community.id,
        );
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _showCreateDialog() async {
    if (_userId == null) {
      _showMessage('Silakan login terlebih dahulu.');
      return;
    }

    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    final locationController = TextEditingController();

    final formKey = GlobalKey<FormState>();

    const categories = [
      'Sepak bola',
      'Futsal',
      'Basket',
      'Badminton',
      'Voli',
      'Lari',
      'Tenis',
      'Lainnya',
    ];

    String category = categories.first;

    final created = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        bool isSubmitting = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text(
                'Buat Komunitas',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameController,
                        maxLength: 60,
                        decoration: const InputDecoration(
                          labelText: 'Nama komunitas',
                          hintText: 'Contoh: Jakarta Futsal Club',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null ||
                              value.trim().isEmpty) {
                            return 'Nama komunitas wajib diisi.';
                          }

                          if (value.trim().length < 3) {
                            return 'Nama minimal 3 karakter.';
                          }

                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: category,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Kategori olahraga',
                          border: OutlineInputBorder(),
                        ),
                        items: categories.map((item) {
                          return DropdownMenuItem<String>(
                            value: item,
                            child: Text(item),
                          );
                        }).toList(),
                        onChanged: isSubmitting
                            ? null
                            : (value) {
                                if (value != null) {
                                  setDialogState(() {
                                    category = value;
                                  });
                                }
                              },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: descriptionController,
                        maxLines: 3,
                        maxLength: 500,
                        decoration: const InputDecoration(
                          labelText: 'Deskripsi komunitas',
                          hintText: 'Jelaskan komunitas Anda',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null ||
                              value.trim().isEmpty) {
                            return 'Deskripsi wajib diisi.';
                          }

                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: locationController,
                        maxLength: 100,
                        decoration: const InputDecoration(
                          labelText: 'Lokasi komunitas',
                          hintText: 'Contoh: Jakarta Selatan',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null ||
                              value.trim().isEmpty) {
                            return 'Lokasi wajib diisi.';
                          }

                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting
                      ? null
                      : () {
                          Navigator.pop(dialogContext, false);
                        },
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) {
                            return;
                          }

                          setDialogState(() {
                            isSubmitting = true;
                          });

                          try {
                            await _service.createCommunity(
                              name: nameController.text.trim(),
                              category: category,
                              description:
                                  descriptionController.text.trim(),
                              location:
                                  locationController.text.trim(),
                            );

                            if (!mounted) return;

                            Navigator.pop(dialogContext, true);
                          } catch (error) {
                            setDialogState(() {
                              isSubmitting = false;
                            });

                            _showMessage(
                              'Gagal membuat komunitas: $error',
                            );
                          }
                        },
                  child: isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Buat Komunitas'),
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

    if (created == true && mounted) {
      await _loadCommunities();
      _showMessage('Komunitas berhasil dibuat.');
    }
  }

  Future<void> _joinCommunity(
    ManagedCommunity community,
  ) async {
    if (_userId == null) {
      _showMessage('Silakan login terlebih dahulu.');
      return;
    }

    try {
      await _service.joinCommunity(community.id);

      if (!mounted) return;

      await _loadCommunities();

      if (!mounted) return;

      _showMessage(
        'Berhasil bergabung dengan ${community.name}.',
      );
    } catch (error) {
      _showMessage('Gagal bergabung: $error');
    }
  }

  Future<void> _leaveCommunity(
    ManagedCommunity community,
  ) async {
    if (_isOwner(community)) {
      _showMessage(
        'Pemilik komunitas tidak dapat keluar dari komunitasnya sendiri.',
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Keluar Komunitas'),
          content: Text(
            'Apakah Anda yakin ingin keluar dari ${community.name}?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await _service.leaveCommunity(community.id);

      if (!mounted) return;

      await _loadCommunities();

      if (!mounted) return;

      _showMessage('Berhasil keluar dari komunitas.');
    } catch (error) {
      _showMessage('Gagal keluar dari komunitas: $error');
    }
  }

  Future<void> _showMembers(
    ManagedCommunity community,
  ) async {
    try {
      final members = await _service.fetchMembers(community.id);

      if (!mounted) return;

      final currentMembership = members.where(
        (member) => member['user_id']?.toString() == _userId,
      );

      final currentRole = currentMembership.isEmpty
          ? (_isOwner(community) ? 'owner' : '')
          : currentMembership.first['role']?.toString() ?? '';

      final canManage = currentRole == 'owner' ||
          currentRole == 'admin';

      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (sheetContext) {
          return SafeArea(
            child: SizedBox(
              height: MediaQuery.of(sheetContext).size.height * 0.65,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.groups_outlined,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Anggota ${community.name}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: members.isEmpty
                        ? const Center(
                            child: Text(
                              'Belum ada anggota komunitas.',
                              style: TextStyle(
                                color: AppColors.mutedText,
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            itemCount: members.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final member = members[index];

                              final memberId =
                                  member['user_id']?.toString() ?? '';

                              final role =
                                  member['role']?.toString() ?? 'member';

                              final isCurrentUser =
                                  memberId == _userId;

                              final canEditThisMember =
                                  canManage &&
                                  !isCurrentUser &&
                                  role != 'owner' &&
                                  (currentRole == 'owner' ||
                                      role == 'member');

                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor:
                                      AppColors.primary.withOpacity(0.1),
                                  child: const Icon(
                                    Icons.person_outline,
                                    color: AppColors.primary,
                                  ),
                                ),
                                title: Text(
                                  isCurrentUser
                                      ? 'Anda'
                                      : 'Anggota ${index + 1}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  _roleLabel(role),
                                ),
                                trailing: canEditThisMember
                                    ? PopupMenuButton<String>(
                                        tooltip: 'Ubah peran',
                                        onSelected: (newRole) async {
                                          try {
                                            await _service.updateMemberRole(
                                              communityId: community.id,
                                              userId: memberId,
                                              role: newRole,
                                            );

                                            if (!mounted) return;

                                            Navigator.pop(sheetContext);

                                            _showMessage(
                                              'Peran anggota berhasil diperbarui.',
                                            );

                                            await _showMembers(community);
                                          } catch (error) {
                                            _showMessage(
                                              'Gagal mengubah peran: $error',
                                            );
                                          }
                                        },
                                        itemBuilder: (context) {
                                          return [
                                            if (role != 'admin')
                                              const PopupMenuItem(
                                                value: 'admin',
                                                child: Text(
                                                  'Jadikan Admin',
                                                ),
                                              ),
                                            if (role != 'member')
                                              const PopupMenuItem(
                                                value: 'member',
                                                child: Text(
                                                  'Jadikan Anggota',
                                                ),
                                              ),
                                          ];
                                        },
                                      )
                                    : Text(
                                        _roleLabel(role),
                                        style: const TextStyle(
                                          color: AppColors.mutedText,
                                          fontSize: 12,
                                        ),
                                      ),
                              );
                            },
                          ),
                  ),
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

  String _roleLabel(String role) {
    switch (role) {
      case 'owner':
        return 'Pemilik';
      case 'admin':
        return 'Admin';
      default:
        return 'Anggota';
    }
  }

  Widget _buildCommunityCard(
    ManagedCommunity community,
  ) {
    final isOwner = _isOwner(community);
    final isMember = _isMember(community);

    return Card(
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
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
                  const Chip(
                    label: Text('Pemilik'),
                    visualDensity: VisualDensity.compact,
                  )
                else if (isMember)
                  const Chip(
                    label: Text('Anggota'),
                    visualDensity: VisualDensity.compact,
                  ),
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
              style: const TextStyle(
                color: AppColors.text,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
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
            const Divider(height: 1),
            const SizedBox(height: 10),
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
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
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

  Widget _buildBody() {
    if (_userId == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.lock_outline,
                size: 56,
                color: AppColors.mutedText,
              ),
              SizedBox(height: 12),
              Text(
                'Silakan login untuk mengelola komunitas.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppColors.primary,
        ),
      );
    }

    if (_communities.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadCommunities,
        child: ListView(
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
              child: Text(
                'Belum ada komunitas.',
                style: TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(height: 8),
            Center(
              child: Text(
                'Buat komunitas baru atau coba lagi nanti.',
                style: TextStyle(
                  color: AppColors.mutedText,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadCommunities,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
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
      floatingActionButton: _userId == null
          ? null
          : FloatingActionButton.extended(
              onPressed: _showCreateDialog,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Buat Komunitas'),
            ),
      body: _buildBody(),
    );
  }
}