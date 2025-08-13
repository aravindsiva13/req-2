import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'mock_api.dart';

// Main User Management Tab
class UserManagementTab extends StatefulWidget {
  final MockApiService apiService;

  UserManagementTab({required this.apiService});

  @override
  _UserManagementTabState createState() => _UserManagementTabState();
}

class _UserManagementTabState extends State<UserManagementTab>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('User Management'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: [
            Tab(icon: Icon(Icons.people), text: 'Users'),
            Tab(icon: Icon(Icons.person_add), text: 'Profile Fields'),
            Tab(icon: Icon(Icons.history), text: 'Activity Logs'),
            Tab(icon: Icon(Icons.notifications), text: 'Notifications'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          UsersListTab(apiService: widget.apiService),
          ProfileFieldsTab(apiService: widget.apiService),
          ActivityLogsTab(apiService: widget.apiService),
          NotificationsTab(apiService: widget.apiService),
        ],
      ),
    );
  }
}

// Users List Tab
class UsersListTab extends StatefulWidget {
  final MockApiService apiService;

  UsersListTab({required this.apiService});

  @override
  _UsersListTabState createState() => _UsersListTabState();
}

class _UsersListTabState extends State<UsersListTab> {
  List<User> _users = [];
  List<User> _filteredUsers = [];
  bool _loading = true;
  String _searchQuery = '';
  UserRole? _roleFilter;
  UserStatus? _statusFilter;
  Set<String> _selectedUsers = {};
  List<String> _visibleColumns = [
    'name', 'email', 'role', 'status', 'lastLogin'
  ];

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() => _loading = true);
    try {
      final users = await widget.apiService.getUsers();
      setState(() {
        _users = users;
        _filteredUsers = users;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading users: $e')),
      );
    }
  }

  void _filterUsers() {
    setState(() {
      _filteredUsers = _users.where((user) {
        final matchesSearch = user.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                             user.email.toLowerCase().contains(_searchQuery.toLowerCase());
        final matchesRole = _roleFilter == null || user.role == _roleFilter;
        final matchesStatus = _statusFilter == null || user.status == _statusFilter;
        
        return matchesSearch && matchesRole && matchesStatus;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        _buildSearchAndFilters(),
        if (_selectedUsers.isNotEmpty) _buildBulkActions(),
        Expanded(child: _buildUsersTable()),
      ],
    );
  }

  Widget _buildSearchAndFilters() {
    return Card(
      margin: EdgeInsets.all(16),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Search users...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) {
                      _searchQuery = value;
                      _filterUsers();
                    },
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: DropdownButtonFormField<UserRole?>(
                    decoration: InputDecoration(
                      labelText: 'Role',
                      border: OutlineInputBorder(),
                    ),
                    value: _roleFilter,
                    items: [
                      DropdownMenuItem(value: null, child: Text('All Roles')),
                      ...UserRole.values.map((role) => DropdownMenuItem(
                        value: role,
                        child: Text(role.toString().split('.').last.toUpperCase()),
                      )),
                    ],
                    onChanged: (value) {
                      setState(() => _roleFilter = value);
                      _filterUsers();
                    },
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: DropdownButtonFormField<UserStatus?>(
                    decoration: InputDecoration(
                      labelText: 'Status',
                      border: OutlineInputBorder(),
                    ),
                    value: _statusFilter,
                    items: [
                      DropdownMenuItem(value: null, child: Text('All Status')),
                      ...UserStatus.values.map((status) => DropdownMenuItem(
                        value: status,
                        child: Text(status.toString().split('.').last.toUpperCase()),
                      )),
                    ],
                    onChanged: (value) {
                      setState(() => _statusFilter = value);
                      _filterUsers();
                    },
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            Row(
              children: [
                ElevatedButton.icon(
                  onPressed: () => _showColumnSelector(),
                  icon: Icon(Icons.view_column),
                  label: Text('Columns'),
                ),
                SizedBox(width: 16),
                ElevatedButton.icon(
                  onPressed: () => _showCreateUserDialog(),
                  icon: Icon(Icons.person_add),
                  label: Text('Add User'),
                ),
                Spacer(),
                Text('${_filteredUsers.length} users'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBulkActions() {
    return Card(
      margin: EdgeInsets.symmetric(horizontal: 16),
      color: Colors.blue.shade50,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            Text('${_selectedUsers.length} selected'),
            Spacer(),
            ElevatedButton.icon(
              onPressed: () => _bulkUpdateStatus(UserStatus.active),
              icon: Icon(Icons.check_circle),
              label: Text('Activate'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            ),
            SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: () => _bulkUpdateStatus(UserStatus.inactive),
              icon: Icon(Icons.pause_circle),
              label: Text('Deactivate'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            ),
            SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: _bulkDelete,
              icon: Icon(Icons.delete),
              label: Text('Delete'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUsersTable() {
    return Card(
      margin: EdgeInsets.all(16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          showCheckboxColumn: true,
          columns: _buildColumns(),
          rows: _filteredUsers.map((user) => DataRow(
            selected: _selectedUsers.contains(user.id),
            onSelectChanged: (selected) {
              setState(() {
                if (selected == true) {
                  _selectedUsers.add(user.id);
                } else {
                  _selectedUsers.remove(user.id);
                }
              });
            },
            cells: _buildCells(user),
          )).toList(),
        ),
      ),
    );
  }

  List<DataColumn> _buildColumns() {
    final allColumns = {
      'name': DataColumn(label: Text('Name')),
      'email': DataColumn(label: Text('Email')),
      'role': DataColumn(label: Text('Role')),
      'status': DataColumn(label: Text('Status')),
      'lastLogin': DataColumn(label: Text('Last Login')),
      'created': DataColumn(label: Text('Created')),
      'actions': DataColumn(label: Text('Actions')),
    };

    return _visibleColumns.map((col) => allColumns[col]!).toList()
      ..add(allColumns['actions']!);
  }

  List<DataCell> _buildCells(User user) {
    final allCells = {
      'name': DataCell(
        Row(
          children: [
            CircleAvatar(
              backgroundImage: user.profileImageUrl != null
                  ? NetworkImage(user.profileImageUrl!)
                  : null,
              child: user.profileImageUrl == null
                  ? Text(user.name.substring(0, 1).toUpperCase())
                  : null,
            ),
            SizedBox(width: 8),
            Text(user.name),
          ],
        ),
      ),
      'email': DataCell(Text(user.email)),
      'role': DataCell(_buildRoleChip(user.role)),
      'status': DataCell(_buildStatusChip(user.status)),
      'lastLogin': DataCell(Text(
        user.lastLoginAt != null
            ? _formatDateTime(user.lastLoginAt!)
            : 'Never',
      )),
      'created': DataCell(Text(_formatDate(user.createdAt))),
      'actions': DataCell(
        PopupMenuButton<String>(
          onSelected: (action) => _handleUserAction(action, user),
          itemBuilder: (context) => [
            PopupMenuItem(value: 'view', child: Text('View Details')),
            PopupMenuItem(value: 'edit', child: Text('Edit')),
            PopupMenuItem(value: 'permissions', child: Text('Permissions')),
            PopupMenuDivider(),
            PopupMenuItem(
              value: user.status == UserStatus.active ? 'deactivate' : 'activate',
              child: Text(user.status == UserStatus.active ? 'Deactivate' : 'Activate'),
            ),
            PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
      ),
    };

    return _visibleColumns.map((col) => allCells[col]!).toList()
      ..add(allCells['actions']!);
  }

  Widget _buildRoleChip(UserRole role) {
    final color = role == UserRole.admin ? Colors.purple : Colors.blue;
    return Chip(
      label: Text(
        role.toString().split('.').last.toUpperCase(),
        style: TextStyle(color: Colors.white, fontSize: 12),
      ),
      backgroundColor: color,
    );
  }

  Widget _buildStatusChip(UserStatus status) {
    final color = status == UserStatus.active ? Colors.green : Colors.grey;
    return Chip(
      label: Text(
        status.toString().split('.').last.toUpperCase(),
        style: TextStyle(color: Colors.white, fontSize: 12),
      ),
      backgroundColor: color,
    );
  }

  void _showColumnSelector() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Select Columns'),
        content: StatefulBuilder(
          builder: (context, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              'name', 'email', 'role', 'status', 'lastLogin', 'created'
            ].map((column) => CheckboxListTile(
              title: Text(column.toUpperCase()),
              value: _visibleColumns.contains(column),
              onChanged: (value) {
                setState(() {
                  if (value == true) {
                    _visibleColumns.add(column);
                  } else {
                    _visibleColumns.remove(column);
                  }
                });
              },
            )).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {});
            },
            child: Text('Apply'),
          ),
        ],
      ),
    );
  }

  void _showCreateUserDialog() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => UserFormScreen(
          apiService: widget.apiService,
          onSaved: _loadUsers,
        ),
      ),
    );
  }

  void _handleUserAction(String action, User user) {
    switch (action) {
      case 'view':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => UserDetailsScreen(
              user: user,
              apiService: widget.apiService,
              onUpdated: _loadUsers,
            ),
          ),
        );
        break;
      case 'edit':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => UserFormScreen(
              apiService: widget.apiService,
              user: user,
              onSaved: _loadUsers,
            ),
          ),
        );
        break;
      case 'permissions':
        _showPermissionsDialog(user);
        break;
      case 'activate':
      case 'deactivate':
        _updateUserStatus(
          user.id,
          action == 'activate' ? UserStatus.active : UserStatus.inactive,
        );
        break;
      case 'delete':
        _deleteUser(user.id);
        break;
    }
  }

  Future<void> _bulkUpdateStatus(UserStatus status) async {
    try {
      for (final userId in _selectedUsers) {
        await widget.apiService.updateUserStatus(userId, status);
      }
      setState(() => _selectedUsers.clear());
      _loadUsers();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Users updated successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating users: $e')),
      );
    }
  }

  Future<void> _bulkDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Users'),
        content: Text('Are you sure you want to delete ${_selectedUsers.length} users?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        for (final userId in _selectedUsers) {
          await widget.apiService.deleteUser(userId);
        }
        setState(() => _selectedUsers.clear());
        _loadUsers();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Users deleted successfully')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting users: $e')),
        );
      }
    }
  }

  Future<void> _updateUserStatus(String userId, UserStatus status) async {
    try {
      await widget.apiService.updateUserStatus(userId, status);
      _loadUsers();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('User status updated successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating user status: $e')),
      );
    }
  }

  Future<void> _deleteUser(String userId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete User'),
        content: Text('Are you sure you want to delete this user?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await widget.apiService.deleteUser(userId);
        _loadUsers();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('User deleted successfully')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting user: $e')),
        );
      }
    }
  }

  void _showPermissionsDialog(User user) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => UserPermissionsScreen(
          user: user,
          apiService: widget.apiService,
          onUpdated: _loadUsers,
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _formatDateTime(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}

// User Form Screen
class UserFormScreen extends StatefulWidget {
  final MockApiService apiService;
  final User? user;
  final VoidCallback onSaved;

  UserFormScreen({
    required this.apiService,
    this.user,
    required this.onSaved,
  });

  @override
  _UserFormScreenState createState() => _UserFormScreenState();
}

class _UserFormScreenState extends State<UserFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  UserRole _selectedRole = UserRole.user;
  UserStatus _selectedStatus = UserStatus.active;
  final Map<String, dynamic> _profileData = {};
  List<UserProfileField> _profileFields = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadProfileFields();
    if (widget.user != null) {
      _nameController.text = widget.user!.name;
      _emailController.text = widget.user!.email;
      _selectedRole = widget.user!.role;
      _selectedStatus = widget.user!.status;
      _profileData.addAll(widget.user!.profileData);
    }
  }

  Future<void> _loadProfileFields() async {
    try {
      final fields = await widget.apiService.getProfileFields();
      setState(() => _profileFields = fields);
    } catch (e) {
      // Handle error
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.user == null ? 'Create User' : 'Edit User'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _saveUser,
            child: _saving
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text('SAVE', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Basic Information', style: Theme.of(context).textTheme.titleLarge),
                    SizedBox(height: 16),
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: 'Full Name',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) =>
                          value?.isEmpty == true ? 'Name is required' : null,
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      controller: _emailController,
                      decoration: InputDecoration(
                        labelText: 'Email',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value?.isEmpty == true) return 'Email is required';
                        if (!value!.contains('@')) return 'Enter valid email';
                        return null;
                      },
                    ),
                    SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<UserRole>(
                            value: _selectedRole,
                            decoration: InputDecoration(
                              labelText: 'Role',
                              border: OutlineInputBorder(),
                            ),
                            items: UserRole.values.map((role) => DropdownMenuItem(
                              value: role,
                              child: Text(role.toString().split('.').last.toUpperCase()),
                            )).toList(),
                            onChanged: (value) => setState(() => _selectedRole = value!),
                          ),
                        ),
                        SizedBox(width: 16),
                        Expanded(
                          child: DropdownButtonFormField<UserStatus>(
                            value: _selectedStatus,
                            decoration: InputDecoration(
                              labelText: 'Status',
                              border: OutlineInputBorder(),
                            ),
                            items: UserStatus.values.map((status) => DropdownMenuItem(
                              value: status,
                              child: Text(status.toString().split('.').last.toUpperCase()),
                            )).toList(),
                            onChanged: (value) => setState(() => _selectedStatus = value!),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (_profileFields.isNotEmpty) ...[
              SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Profile Information', style: Theme.of(context).textTheme.titleLarge),
                      SizedBox(height: 16),
                      ..._profileFields.map((field) => Padding(
                        padding: EdgeInsets.only(bottom: 16),
                        child: _buildProfileField(field),
                      )).toList(),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildProfileField(UserProfileField field) {
    switch (field.type) {
      case 'text':
        return TextFormField(
          decoration: InputDecoration(
            labelText: field.name + (field.required ? ' *' : ''),
            border: OutlineInputBorder(),
          ),
          initialValue: _profileData[field.id]?.toString() ?? '',
          validator: field.required
              ? (value) => value?.isEmpty == true ? '${field.name} is required' : null
              : null,
          onChanged: (value) => _profileData[field.id] = value,
        );
      case 'dropdown':
        return DropdownButtonFormField<String>(
          decoration: InputDecoration(
            labelText: field.name + (field.required ? ' *' : ''),
            border: OutlineInputBorder(),
          ),
          value: _profileData[field.id],
          items: field.options.map((option) => DropdownMenuItem(
            value: option,
            child: Text(option),
          )).toList(),
          validator: field.required
              ? (value) => value == null ? 'Please select ${field.name}' : null
              : null,
          onChanged: (value) => setState(() => _profileData[field.id] = value),
        );
      case 'date':
        return TextFormField(
          decoration: InputDecoration(
            labelText: field.name + (field.required ? ' *' : ''),
            border: OutlineInputBorder(),
            suffixIcon: Icon(Icons.calendar_today),
          ),
          readOnly: true,
          controller: TextEditingController(
            text: _profileData[field.id] != null
                ? _formatDate(_profileData[field.id])
                : '',
          ),
          validator: field.required
              ? (value) => value?.isEmpty == true ? 'Please select ${field.name}' : null
              : null,
          onTap: () => _selectDate(field),
        );
      default:
        return SizedBox.shrink();
    }
  }

  Future<void> _selectDate(UserProfileField field) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        _profileData[field.id] = picked;
      });
    }
  }

  Future<void> _saveUser() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final user = User(
        id: widget.user?.id ?? '',
        name: _nameController.text,
        email: _emailController.text,
        role: _selectedRole,
        status: _selectedStatus,
        createdAt: widget.user?.createdAt ?? DateTime.now(),
        profileData: _profileData,
      );

      if (widget.user == null) {
        await widget.apiService.createUser(user);
      } else {
        await widget.apiService.updateUser(user);
      }

      widget.onSaved();
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('User saved successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving user: $e')),
      );
    } finally {
      setState(() => _saving = false);
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

// User Details Screen
// User Details Screen
class UserDetailsScreen extends StatefulWidget {
  final User user;
  final MockApiService apiService;
  final VoidCallback onUpdated;

  UserDetailsScreen({
    required this.user,
    required this.apiService,
    required this.onUpdated,
  });

  @override
  _UserDetailsScreenState createState() => _UserDetailsScreenState();
}

class _UserDetailsScreenState extends State<UserDetailsScreen> {
  List<ActivityLog> _activityLogs = [];
  List<Request> _userRequests = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    setState(() => _loading = true);
    try {
      final logs = await widget.apiService.getUserActivityLogs(widget.user.id);
      final requests = await widget.apiService.getRequests(userId: widget.user.id);
      setState(() {
        _activityLogs = logs;
        _userRequests = requests;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.user.name),
        actions: [
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => UserFormScreen(
                  apiService: widget.apiService,
                  user: widget.user,
                  onSaved: widget.onUpdated,
                ),
              ),
            ),
            icon: Icon(Icons.edit),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundImage: widget.user.profileImageUrl != null
                            ? NetworkImage(widget.user.profileImageUrl!)
                            : null,
                        child: widget.user.profileImageUrl == null
                            ? Text(
                                widget.user.name.substring(0, 1).toUpperCase(),
                                style: TextStyle(fontSize: 24),
                              )
                            : null,
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.user.name,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            Text(widget.user.email),
                            SizedBox(height: 8),
                            Row(
                              children: [
                                _buildRoleChip(widget.user.role),
                                SizedBox(width: 8),
                                _buildStatusChip(widget.user.status),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16),
                  _buildInfoRow('Created', _formatDate(widget.user.createdAt)),
                  _buildInfoRow(
                    'Last Login',
                    widget.user.lastLoginAt != null
                        ? _formatDateTime(widget.user.lastLoginAt!)
                        : 'Never',
                  ),
                  if (widget.user.profileData.isNotEmpty) ...[
                    SizedBox(height: 16),
                    Text('Profile Information', style: Theme.of(context).textTheme.titleMedium),
                    SizedBox(height: 8),
                    ...widget.user.profileData.entries.map((entry) =>
                        _buildInfoRow(entry.key, entry.value.toString())),
                  ],
                ],
              ),
            ),
          ),
          SizedBox(height: 16),
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Requests Summary', style: Theme.of(context).textTheme.titleMedium),
                  SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatCard(
                          'Total Requests',
                          _userRequests.length.toString(),
                          Icons.list_alt,
                          Colors.blue,
                        ),
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: _buildStatCard(
                          'Pending',
                          _userRequests.where((r) => r.status.toLowerCase().contains('pending')).length.toString(),
                          Icons.pending,
                          Colors.orange,
                        ),
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: _buildStatCard(
                          'Approved',
                          _userRequests.where((r) => r.status.toLowerCase().contains('approved')).length.toString(),
                          Icons.check_circle,
                          Colors.green,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_activityLogs.isNotEmpty) ...[
            SizedBox(height: 16),
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Recent Activity', style: Theme.of(context).textTheme.titleMedium),
                    SizedBox(height: 16),
                    ..._activityLogs.take(5).map((log) => ListTile(
                      leading: Icon(_getActivityIcon(log.action)),
                      title: Text(log.description),
                      subtitle: Text(_formatDateTime(log.timestamp)),
                      dense: true,
                    )),
                    if (_activityLogs.length > 5)
                      TextButton(
                        onPressed: () => _showAllActivity(),
                        child: Text('View All Activity'),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRoleChip(UserRole role) {
    final color = role == UserRole.admin ? Colors.purple : Colors.blue;
    return Chip(
      label: Text(
        role.toString().split('.').last.toUpperCase(),
        style: TextStyle(color: Colors.white, fontSize: 12),
      ),
      backgroundColor: color,
    );
  }

  Widget _buildStatusChip(UserStatus status) {
    final color = status == UserStatus.active ? Colors.green : Colors.grey;
    return Chip(
      label: Text(
        status.toString().split('.').last.toUpperCase(),
        style: TextStyle(color: Colors.white, fontSize: 12),
      ),
      backgroundColor: color,
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
          SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          SizedBox(height: 4),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(color: color),
          ),
        ],
      ),
    );
  }

  IconData _getActivityIcon(String action) {
    switch (action.toLowerCase()) {
      case 'login':
        return Icons.login;
      case 'logout':
        return Icons.logout;
      case 'request_created':
        return Icons.add_circle;
      case 'request_updated':
        return Icons.edit;
      case 'profile_updated':
        return Icons.person;
      default:
        return Icons.info;
    }
  }

  void _showAllActivity() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => UserActivityScreen(
          user: widget.user,
          apiService: widget.apiService,
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _formatDateTime(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}

// User Permissions Screen
class UserPermissionsScreen extends StatefulWidget {
  final User user;
  final MockApiService apiService;
  final VoidCallback onUpdated;

  UserPermissionsScreen({
    required this.user,
    required this.apiService,
    required this.onUpdated,
  });

  @override
  _UserPermissionsScreenState createState() => _UserPermissionsScreenState();
}

class _UserPermissionsScreenState extends State<UserPermissionsScreen> {
  List<Permission> _allPermissions = [];
  Set<String> _userPermissions = {};
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _userPermissions.addAll(widget.user.permissions);
    _loadPermissions();
  }

  Future<void> _loadPermissions() async {
    setState(() => _loading = true);
    try {
      final permissions = await widget.apiService.getPermissions();
      setState(() {
        _allPermissions = permissions;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text('User Permissions')),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Permissions: ${widget.user.name}'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _savePermissions,
            child: _saving
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text('SAVE', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'User Role: ${widget.user.role.toString().split('.').last.toUpperCase()}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  SizedBox(height: 8),
                  Text(
                    widget.user.role == UserRole.admin
                        ? 'Admin users have additional permissions that can be customized below.'
                        : 'Regular users have basic permissions. Additional permissions can be granted below.',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 16),
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Available Permissions', style: Theme.of(context).textTheme.titleMedium),
                  SizedBox(height: 16),
                  ..._allPermissions.map((permission) => CheckboxListTile(
                    title: Text(permission.name),
                    subtitle: Text(permission.description),
                    value: _userPermissions.contains(permission.id),
                    onChanged: (value) {
                      setState(() {
                        if (value == true) {
                          _userPermissions.add(permission.id);
                        } else {
                          _userPermissions.remove(permission.id);
                        }
                      });
                    },
                  )),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _savePermissions() async {
    setState(() => _saving = true);
    try {
      await widget.apiService.updateUserPermissions(
        widget.user.id,
        _userPermissions.toList(),
      );
      widget.onUpdated();
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Permissions updated successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating permissions: $e')),
      );
    } finally {
      setState(() => _saving = false);
    }
  }
}

// Profile Fields Tab
class ProfileFieldsTab extends StatefulWidget {
  final MockApiService apiService;

  ProfileFieldsTab({required this.apiService});

  @override
  _ProfileFieldsTabState createState() => _ProfileFieldsTabState();
}

class _ProfileFieldsTabState extends State<ProfileFieldsTab> {
  List<UserProfileField> _profileFields = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProfileFields();
  }

  Future<void> _loadProfileFields() async {
    setState(() => _loading = true);
    try {
      final fields = await widget.apiService.getProfileFields();
      setState(() {
        _profileFields = fields;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      body: ListView.builder(
        padding: EdgeInsets.all(16),
        itemCount: _profileFields.length,
        itemBuilder: (context, index) {
          final field = _profileFields[index];
          return Card(
            margin: EdgeInsets.only(bottom: 16),
            child: ListTile(
              title: Text(field.name),
              subtitle: Text('${field.type.toUpperCase()} ${field.required ? '(Required)' : ''}'),
              trailing: PopupMenuButton(
                onSelected: (value) {
                  if (value == 'edit') {
                    _editProfileField(field);
                  } else if (value == 'delete') {
                    _deleteProfileField(field.id);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _createProfileField,
        child: Icon(Icons.add),
      ),
    );
  }

  void _createProfileField() {
    _showProfileFieldDialog();
  }

  void _editProfileField(UserProfileField field) {
    _showProfileFieldDialog(field: field);
  }

  void _showProfileFieldDialog({UserProfileField? field}) {
    showDialog(
      context: context,
      builder: (context) => ProfileFieldDialog(
        field: field,
        onSave: (savedField) async {
          if (field == null) {
            await widget.apiService.createProfileField(savedField);
          } else {
            await widget.apiService.updateProfileField(savedField);
          }
          _loadProfileFields();
        },
      ),
    );
  }

  Future<void> _deleteProfileField(String fieldId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Profile Field'),
        content: Text('Are you sure you want to delete this profile field?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await widget.apiService.deleteProfileField(fieldId);
        _loadProfileFields();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Profile field deleted successfully')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting profile field: $e')),
        );
      }
    }
  }
}

// Profile Field Dialog
class ProfileFieldDialog extends StatefulWidget {
  final UserProfileField? field;
  final Function(UserProfileField) onSave;

  ProfileFieldDialog({this.field, required this.onSave});

  @override
  _ProfileFieldDialogState createState() => _ProfileFieldDialogState();
}

class _ProfileFieldDialogState extends State<ProfileFieldDialog> {
  final _nameController = TextEditingController();
  String _selectedType = 'text';
  bool _required = false;
  final List<String> _options = [];

  @override
  void initState() {
    super.initState();
    if (widget.field != null) {
      _nameController.text = widget.field!.name;
      _selectedType = widget.field!.type;
      _required = widget.field!.required;
      _options.addAll(widget.field!.options);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.field == null ? 'Add Profile Field' : 'Edit Profile Field'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: InputDecoration(labelText: 'Field Name'),
            ),
            SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedType,
              decoration: InputDecoration(labelText: 'Field Type'),
              items: ['text', 'dropdown', 'date'].map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Text(type.toUpperCase()),
                );
              }).toList(),
              onChanged: (value) {
                setState(() => _selectedType = value!);
              },
            ),
            SizedBox(height: 16),
            CheckboxListTile(
              title: Text('Required'),
              value: _required,
              onChanged: (value) => setState(() => _required = value!),
            ),
            if (_selectedType == 'dropdown') ...[
              SizedBox(height: 16),
              Text('Options:'),
              ..._options.asMap().entries.map((entry) {
                return ListTile(
                  title: Text(entry.value),
                  trailing: IconButton(
                    icon: Icon(Icons.delete),
                    onPressed: () =>
                        setState(() => _options.removeAt(entry.key)),
                  ),
                );
              }).toList(),
              TextButton(
                onPressed: _addOption,
                child: Text('Add Option'),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel'),
        ),
        TextButton(
          onPressed: _saveField,
          child: Text('Save'),
        ),
      ],
    );
  }

  void _addOption() {
    showDialog(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: Text('Add Option'),
          content: TextField(
            controller: controller,
            decoration: InputDecoration(labelText: 'Option Value'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                if (controller.text.isNotEmpty) {
                  setState(() => _options.add(controller.text));
                  Navigator.pop(context);
                }
              },
              child: Text('Add'),
            ),
          ],
        );
      },
    );
  }

  void _saveField() {
    if (_nameController.text.isEmpty) return;
    if (_selectedType == 'dropdown' && _options.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please add at least one option for dropdown field')),
      );
      return;
    }

    final field = UserProfileField(
      id: widget.field?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameController.text,
      type: _selectedType,
      required: _required,
      options: _selectedType == 'dropdown' ? _options : [],
    );

    widget.onSave(field);
    Navigator.pop(context);
  }
}

// Activity Logs Tab
class ActivityLogsTab extends StatefulWidget {
  final MockApiService apiService;

  ActivityLogsTab({required this.apiService});

  @override
  _ActivityLogsTabState createState() => _ActivityLogsTabState();
}

class _ActivityLogsTabState extends State<ActivityLogsTab> {
  List<ActivityLog> _activityLogs = [];
  bool _loading = true;
  String _searchQuery = '';
  String? _actionFilter;

  @override
  void initState() {
    super.initState();
    _loadActivityLogs();
  }

  Future<void> _loadActivityLogs() async {
    setState(() => _loading = true);
    try {
      final logs = await widget.apiService.getAllActivityLogs();
      setState(() {
        _activityLogs = logs;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  List<ActivityLog> get _filteredLogs {
    return _activityLogs.where((log) {
      final matchesSearch = log.userName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                           log.description.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesAction = _actionFilter == null || log.action == _actionFilter;
      return matchesSearch && matchesAction;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Center(child: CircularProgressIndicator());
    }

    final uniqueActions = _activityLogs.map((log) => log.action).toSet().toList();

    return Column(
      children: [
        Card(
          margin: EdgeInsets.all(16),
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Search activity...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) {
                      setState(() => _searchQuery = value);
                    },
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    decoration: InputDecoration(
                      labelText: 'Action',
                      border: OutlineInputBorder(),
                    ),
                    value: _actionFilter,
                    items: [
                      DropdownMenuItem(value: null, child: Text('All Actions')),
                      ...uniqueActions.map((action) => DropdownMenuItem(
                        value: action,
                        child: Text(action.toUpperCase()),
                      )),
                    ],
                    onChanged: (value) {
                      setState(() => _actionFilter = value);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.symmetric(horizontal: 16),
            itemCount: _filteredLogs.length,
            itemBuilder: (context, index) {
              final log = _filteredLogs[index];
              return Card(
                margin: EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    child: Icon(_getActivityIcon(log.action)),
                  ),
                  title: Text(log.description),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('by ${log.userName}'),
                      Text(_formatDateTime(log.timestamp)),
                      if (log.ipAddress != null) Text('IP: ${log.ipAddress}'),
                    ],
                  ),
                  trailing: Chip(
                    label: Text(log.action.toUpperCase()),
                    backgroundColor: _getActionColor(log.action),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  IconData _getActivityIcon(String action) {
    switch (action.toLowerCase()) {
      case 'login':
        return Icons.login;
      case 'logout':
        return Icons.logout;
      case 'request_created':
        return Icons.add_circle;
      case 'request_updated':
        return Icons.edit;
      case 'user_created':
        return Icons.person_add;
      case 'user_updated':
        return Icons.person;
      case 'status_changed':
        return Icons.update;
      default:
        return Icons.info;
    }
  }

  Color _getActionColor(String action) {
    switch (action.toLowerCase()) {
      case 'login':
        return Colors.green;
      case 'logout':
        return Colors.grey;
      case 'request_created':
        return Colors.blue;
      case 'request_updated':
        return Colors.orange;
      case 'user_created':
        return Colors.purple;
      case 'user_updated':
        return Colors.indigo;
      case 'status_changed':
        return Colors.amber;
      default:
        return Colors.grey;
    }
  }

  String _formatDateTime(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}

// User Activity Screen (for detailed view)
class UserActivityScreen extends StatelessWidget {
  final User user;
  final MockApiService apiService;

  UserActivityScreen({
    required this.user,
    required this.apiService,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${user.name} - Activity'),
      ),
      body: FutureBuilder<List<ActivityLog>>(
        future: apiService.getUserActivityLogs(user.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(child: Text('No activity found'));
          }

          final logs = snapshot.data!;
          return ListView.builder(
            padding: EdgeInsets.all(16),
            itemCount: logs.length,
            itemBuilder: (context, index) {
              final log = logs[index];
              return Card(
                margin: EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    child: Icon(_getActivityIcon(log.action)),
                  ),
                  title: Text(log.description),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_formatDateTime(log.timestamp)),
                      if (log.ipAddress != null) Text('IP: ${log.ipAddress}'),
                    ],
                  ),
                  trailing: Chip(
                    label: Text(log.action.toUpperCase()),
                    backgroundColor: _getActionColor(log.action),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  IconData _getActivityIcon(String action) {
    switch (action.toLowerCase()) {
      case 'login':
        return Icons.login;
      case 'logout':
        return Icons.logout;
      case 'request_created':
        return Icons.add_circle;
      case 'request_updated':
        return Icons.edit;
      case 'profile_updated':
        return Icons.person;
      default:
        return Icons.info;
    }
  }

  Color _getActionColor(String action) {
    switch (action.toLowerCase()) {
      case 'login':
        return Colors.green;
      case 'logout':
        return Colors.grey;
      case 'request_created':
        return Colors.blue;
      case 'request_updated':
        return Colors.orange;
      case 'profile_updated':
        return Colors.indigo;
      default:
        return Colors.grey;
    }
  }

  String _formatDateTime(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}

// Notifications Tab
class NotificationsTab extends StatefulWidget {
  final MockApiService apiService;

  NotificationsTab({required this.apiService});

  @override
  _NotificationsTabState createState() => _NotificationsTabState();
}

class _NotificationsTabState extends State<NotificationsTab> {
  List<UserNotification> _notifications = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() => _loading = true);
    try {
      final notifications = await widget.apiService.getNotifications();
      setState(() {
        _notifications = notifications;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      body: ListView.builder(
        padding: EdgeInsets.all(16),
        itemCount: _notifications.length,
        itemBuilder: (context, index) {
          final notification = _notifications[index];
          return Card(
            margin: EdgeInsets.only(bottom: 16),
            child: ListTile(
              title: Text(notification.title),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(notification.message),
                  SizedBox(height: 4),
                  Text(
                    'Sent by ${notification.senderName} • ${_formatDateTime(notification.createdAt)}',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  Text(
                    'Recipients: ${notification.targetUserIds.length}',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
              trailing: PopupMenuButton(
                onSelected: (value) {
                  if (value == 'delete') {
                    _deleteNotification(notification.id);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showSendNotificationDialog,
        child: Icon(Icons.send),
      ),
    );
  }

  void _showSendNotificationDialog() {
    showDialog(
      context: context,
      builder: (context) => SendNotificationDialog(
        apiService: widget.apiService,
        onSent: _loadNotifications,
      ),
    );
  }

  Future<void> _deleteNotification(String notificationId) async {
    try {
      await widget.apiService.deleteNotification(notificationId);
      _loadNotifications();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Notification deleted')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error deleting notification: $e')),
      );
    }
  }

  String _formatDateTime(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}

// Send Notification Dialog
class SendNotificationDialog extends StatefulWidget {
  final MockApiService apiService;
  final VoidCallback onSent;

  SendNotificationDialog({
    required this.apiService,
    required this.onSent,
  });

  @override
  _SendNotificationDialogState createState() => _SendNotificationDialogState();
}

class _SendNotificationDialogState extends State<SendNotificationDialog> {
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  List<User> _allUsers = [];
  Set<String> _selectedUsers = {};
  bool _sendToAll = false;
  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() => _loading = true);
    try {
      final users = await widget.apiService.getUsers();
      setState(() {
        _allUsers = users.where((u) => u.status == UserStatus.active).toList();
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Send Notification'),
      content: Container(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
              ),
              SizedBox(height: 16),
              TextField(
                controller: _messageController,
                decoration: InputDecoration(
                  labelText: 'Message',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              SizedBox(height: 16),
              CheckboxListTile(
                title: Text('Send to all users'),
                value: _sendToAll,
                onChanged: (value) {
                  setState(() {
                    _sendToAll = value!;
                    if (_sendToAll) {
                      _selectedUsers = _allUsers.map((u) => u.id).toSet();
                    } else {
                      _selectedUsers.clear();
                    }
                  });
                },
              ),
              if (!_sendToAll && !_loading) ...[
                SizedBox(height: 8),
                Text('Select Recipients:'),
                SizedBox(height: 8),
                Container(
                  height: 200,
                  child: ListView.builder(
                    itemCount: _allUsers.length,
                    itemBuilder: (context, index) {
                      final user = _allUsers[index];
                      return CheckboxListTile(
                        title: Text(user.name),
                        subtitle: Text(user.email),
                        value: _selectedUsers.contains(user.id),
                        onChanged: (value) {
                          setState(() {
                            if (value == true) {
                              _selectedUsers.add(user.id);
                            } else {
                              _selectedUsers.remove(user.id);
                            }
                          });
                        },
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _sending ? null : _sendNotification,
          child: _sending
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text('Send'),
        ),
      ],
    );
  }

  Future<void> _sendNotification() async {
    if (_titleController.text.isEmpty || _messageController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please fill in all fields')),
      );
      return;
    }

    if (_selectedUsers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please select at least one recipient')),
      );
      return;
    }

    setState(() => _sending = true);
    try {
      final notification = UserNotification(
        id: '',
        title: _titleController.text,
        message: _messageController.text,
        createdAt: DateTime.now(),
        targetUserIds: _selectedUsers.toList(),
        senderName: 'Admin', // In real app, get current admin name
      );

      await widget.apiService.sendNotification(notification);
      widget.onSent();
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Notification sent successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error sending notification: $e')),
      );
    } finally {
      setState(() => _sending = false);
    }
  }
}