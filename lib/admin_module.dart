

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'mock_api.dart';
import 'user_management_module.dart';

class AdminDashboard extends StatefulWidget {
  @override
  _AdminDashboardState createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final MockApiService _apiService = MockApiService();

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
        title: Text('Admin Dashboard'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: [
            Tab(icon: Icon(Icons.category), text: 'Request Types'),
            Tab(icon: Icon(Icons.list_alt), text: 'All Requests'),
            Tab(icon: Icon(Icons.people), text: 'User Management'),
            Tab(icon: Icon(Icons.trending_up), text: 'Analytics'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          RequestTypesTab(apiService: _apiService),
          AllRequestsTab(apiService: _apiService),
          UserManagementTab(apiService: _apiService),
          AnalyticsTab(apiService: _apiService),
        ],
      ),
    );
  }
}

class RequestTypesTab extends StatefulWidget {
  final MockApiService apiService;

  RequestTypesTab({required this.apiService});

  @override
  _RequestTypesTabState createState() => _RequestTypesTabState();
}

class _RequestTypesTabState extends State<RequestTypesTab> {
  List<RequestType> _requestTypes = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadRequestTypes();
  }

  Future<void> _loadRequestTypes() async {
    setState(() => _loading = true);
    try {
      final types = await widget.apiService.getRequestTypes();
      setState(() {
        _requestTypes = types;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading request types: $e')),
      );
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
        itemCount: _requestTypes.length,
        itemBuilder: (context, index) {
          final type = _requestTypes[index];
          return Card(
            margin: EdgeInsets.only(bottom: 16),
            child: ListTile(
              title: Text(type.name),
              subtitle: Text(type.description),
              trailing: PopupMenuButton(
                onSelected: (value) {
                  if (value == 'edit') {
                    _editRequestType(type);
                  } else if (value == 'delete') {
                    _deleteRequestType(type.id);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
              onTap: () => _viewRequestTypeDetails(type),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _createNewRequestType,
        child: Icon(Icons.add),
      ),
    );
  }

  void _createNewRequestType() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RequestTypeFormScreen(
          apiService: widget.apiService,
          onSaved: _loadRequestTypes,
        ),
      ),
    );
  }

  void _editRequestType(RequestType type) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RequestTypeFormScreen(
          apiService: widget.apiService,
          requestType: type,
          onSaved: _loadRequestTypes,
        ),
      ),
    );
  }

  void _deleteRequestType(String typeId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Request Type'),
        content: Text('Are you sure you want to delete this request type?'),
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
        await widget.apiService.deleteRequestType(typeId);
        _loadRequestTypes();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Request type deleted successfully')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting request type: $e')),
        );
      }
    }
  }

  void _viewRequestTypeDetails(RequestType type) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RequestTypeDetailsScreen(requestType: type),
      ),
    );
  }
}

class RequestTypeFormScreen extends StatefulWidget {
  final MockApiService apiService;
  final RequestType? requestType;
  final VoidCallback onSaved;

  RequestTypeFormScreen({
    required this.apiService,
    this.requestType,
    required this.onSaved,
  });

  @override
  _RequestTypeFormScreenState createState() => _RequestTypeFormScreenState();
}

class _RequestTypeFormScreenState extends State<RequestTypeFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final List<CustomField> _fields = [];
  final List<String> _statusWorkflow = ['Pending'];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.requestType != null) {
      _nameController.text = widget.requestType!.name;
      _descriptionController.text = widget.requestType!.description;
      _fields.addAll(widget.requestType!.fields);
      _statusWorkflow.clear();
      _statusWorkflow.addAll(widget.requestType!.statusWorkflow);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.requestType == null ? 'Create Request Type' : 'Edit Request Type'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _saveRequestType,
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
            TextFormField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Request Type Name',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  value?.isEmpty == true ? 'Name is required' : null,
            ),
            SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              decoration: InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
              validator: (value) =>
                  value?.isEmpty == true ? 'Description is required' : null,
            ),
            SizedBox(height: 24),
            _buildFieldsSection(),
            SizedBox(height: 24),
            _buildStatusWorkflowSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Custom Fields', style: Theme.of(context).textTheme.titleLarge),
            ElevatedButton.icon(
              onPressed: _addField,
              icon: Icon(Icons.add),
              label: Text('Add Field'),
            ),
          ],
        ),
        SizedBox(height: 16),
        ..._fields.asMap().entries.map((entry) {
          int index = entry.key;
          CustomField field = entry.value;
          return Card(
            margin: EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(field.name),
              subtitle: Text(_getFieldTypeDisplay(field.type)),
              trailing: IconButton(
                icon: Icon(Icons.delete),
                onPressed: () => _removeField(index),
              ),
              onTap: () => _editField(index),
            ),
          );
        }).toList(),
      ],
    );
  }

  Widget _buildStatusWorkflowSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Status Workflow', style: Theme.of(context).textTheme.titleLarge),
            ElevatedButton.icon(
              onPressed: _addStatus,
              icon: Icon(Icons.add),
              label: Text('Add Status'),
            ),
          ],
        ),
        SizedBox(height: 16),
        ..._statusWorkflow.asMap().entries.map((entry) {
          int index = entry.key;
          String status = entry.value;
          return Card(
            margin: EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(child: Text('${index + 1}')),
              title: Text(status),
              trailing: index == 0
                  ? null
                  : IconButton(
                      icon: Icon(Icons.delete),
                      onPressed: () => _removeStatus(index),
                    ),
              onTap: index == 0 ? null : () => _editStatus(index),
            ),
          );
        }).toList(),
      ],
    );
  }

  void _addField() {
    showDialog(
      context: context,
      builder: (context) => FieldFormDialog(
        onSave: (field) {
          setState(() => _fields.add(field));
        },
      ),
    );
  }

  void _editField(int index) {
    showDialog(
      context: context,
      builder: (context) => FieldFormDialog(
        field: _fields[index],
        onSave: (field) {
          setState(() => _fields[index] = field);
        },
      ),
    );
  }

  void _removeField(int index) {
    setState(() => _fields.removeAt(index));
  }

  void _addStatus() {
    showDialog(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: Text('Add Status'),
          content: TextField(
            controller: controller,
            decoration: InputDecoration(labelText: 'Status Name'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                if (controller.text.isNotEmpty) {
                  setState(() => _statusWorkflow.add(controller.text));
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

  void _editStatus(int index) {
    final controller = TextEditingController(text: _statusWorkflow[index]);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit Status'),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(labelText: 'Status Name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                setState(() => _statusWorkflow[index] = controller.text);
                Navigator.pop(context);
              }
            },
            child: Text('Save'),
          ),
        ],
      ),
    );
  }

  void _removeStatus(int index) {
    setState(() => _statusWorkflow.removeAt(index));
  }

  Future<void> _saveRequestType() async {
    if (!_formKey.currentState!.validate()) return;
    if (_fields.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please add at least one field')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final requestType = RequestType(
        id: widget.requestType?.id ?? '',
        name: _nameController.text,
        description: _descriptionController.text,
        fields: _fields,
        statusWorkflow: _statusWorkflow,
      );

      if (widget.requestType == null) {
        await widget.apiService.createRequestType(requestType);
      } else {
        await widget.apiService.updateRequestType(requestType);
      }

      widget.onSaved();
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Request type saved successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving request type: $e')),
      );
    } finally {
      setState(() => _saving = false);
    }
  }

  String _getFieldTypeDisplay(FieldType type) {
    switch (type) {
      case FieldType.text:
        return 'Text';
      case FieldType.number:
        return 'Number';
      case FieldType.dropdown:
        return 'Dropdown';
      case FieldType.date:
        return 'Date';
    }
  }
}

class FieldFormDialog extends StatefulWidget {
  final CustomField? field;
  final Function(CustomField) onSave;

  FieldFormDialog({this.field, required this.onSave});

  @override
  _FieldFormDialogState createState() => _FieldFormDialogState();
}

class _FieldFormDialogState extends State<FieldFormDialog> {
  final _nameController = TextEditingController();
  FieldType _selectedType = FieldType.text;
  bool _required = true;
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
      title: Text(widget.field == null ? 'Add Field' : 'Edit Field'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: InputDecoration(labelText: 'Field Name'),
            ),
            SizedBox(height: 16),
            DropdownButtonFormField<FieldType>(
              value: _selectedType,
              decoration: InputDecoration(labelText: 'Field Type'),
              items: FieldType.values.map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Text(type.toString().split('.').last.toUpperCase()),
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
            if (_selectedType == FieldType.dropdown) ...[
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
    if (_selectedType == FieldType.dropdown && _options.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please add at least one option for dropdown field')),
      );
      return;
    }

    final field = CustomField(
      id: widget.field?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameController.text,
      type: _selectedType,
      required: _required,
      options: _selectedType == FieldType.dropdown ? _options : [],
    );

    widget.onSave(field);
    Navigator.pop(context);
  }
}

class RequestTypeDetailsScreen extends StatelessWidget {
  final RequestType requestType;

  RequestTypeDetailsScreen({required this.requestType});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(requestType.name),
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
                  Text('Description', style: Theme.of(context).textTheme.titleMedium),
                  SizedBox(height: 8),
                  Text(requestType.description),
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
                  Text('Fields', style: Theme.of(context).textTheme.titleMedium),
                  SizedBox(height: 8),
                  ...requestType.fields.map((field) => ListTile(
                    title: Text(field.name),
                    subtitle: Text(field.type.toString().split('.').last.toUpperCase()),
                    trailing: field.required ? Icon(Icons.star, color: Colors.red) : null,
                  )).toList(),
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
                  Text('Status Workflow', style: Theme.of(context).textTheme.titleMedium),
                  SizedBox(height: 8),
                  ...requestType.statusWorkflow.asMap().entries.map((entry) => ListTile(
                    leading: CircleAvatar(child: Text('${entry.key + 1}')),
                    title: Text(entry.value),
                  )).toList(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AllRequestsTab extends StatefulWidget {
  final MockApiService apiService;

  AllRequestsTab({required this.apiService});

  @override
  _AllRequestsTabState createState() => _AllRequestsTabState();
}

class _AllRequestsTabState extends State<AllRequestsTab> {
  List<Request> _requests = [];
  List<RequestType> _requestTypes = [];
  bool _loading = true;
  String _selectedFilter = 'All';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final requests = await widget.apiService.getRequests();
      final types = await widget.apiService.getRequestTypes();
      setState(() {
        _requests = requests;
        _requestTypes = types;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading requests: $e')),
      );
    }
  }

  List<Request> get _filteredRequests {
    if (_selectedFilter == 'All') return _requests;
    return _requests.where((r) => r.status == _selectedFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Center(child: CircularProgressIndicator());
    }

    final uniqueStatuses = _requests.map((r) => r.status).toSet().toList();
    uniqueStatuses.insert(0, 'All');

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.all(16),
          child: DropdownButtonFormField<String>(
            value: _selectedFilter,
            decoration: InputDecoration(
              labelText: 'Filter by Status',
              border: OutlineInputBorder(),
            ),
            items: uniqueStatuses.map((status) {
              return DropdownMenuItem(
                value: status,
                child: Text(status),
              );
            }).toList(),
            onChanged: (value) => setState(() => _selectedFilter = value!),
          ),
        ),
        Expanded(
          child: _filteredRequests.isEmpty
              ? Center(child: Text('No requests found'))
              : ListView.builder(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _filteredRequests.length,
                  itemBuilder: (context, index) {
                    final request = _filteredRequests[index];
                    return Card(
                      margin: EdgeInsets.only(bottom: 16),
                      child: ListTile(
                        title: Text(request.typeName),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Submitted by: ${request.submittedBy}'),
                            Text('Status: ${request.status}'),
                            Text('Date: ${_formatDate(request.submittedAt)}'),
                          ],
                        ),
                        trailing: _buildStatusChip(request.status),
                        onTap: () => _viewRequestDetails(request),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    if (status.toLowerCase().contains('pending')) {
      color = Colors.orange;
    } else if (status.toLowerCase().contains('approved') || 
               status.toLowerCase().contains('completed') || 
               status.toLowerCase().contains('delivered')) {
      color = Colors.green;
    } else if (status.toLowerCase().contains('rejected')) {
      color = Colors.red;
    } else {
      color = Colors.blue;
    }

    return Chip(
      label: Text(status, style: TextStyle(color: Colors.white, fontSize: 12)),
      backgroundColor: color,
    );
  }

  void _viewRequestDetails(Request request) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RequestDetailsScreen(
          request: request,
          apiService: widget.apiService,
          onStatusUpdated: _loadData,
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

class RequestDetailsScreen extends StatefulWidget {
  final Request request;
  final MockApiService apiService;
  final VoidCallback onStatusUpdated;

  RequestDetailsScreen({
    required this.request,
    required this.apiService,
    required this.onStatusUpdated,
  });

  @override
  _RequestDetailsScreenState createState() => _RequestDetailsScreenState();
}

class _RequestDetailsScreenState extends State<RequestDetailsScreen> {
  RequestType? _requestType;
  bool _loading = true;
  bool _updating = false;

  @override
  void initState() {
    super.initState();
    _loadRequestType();
  }

  Future<void> _loadRequestType() async {
    try {
      final type = await widget.apiService.getRequestTypeById(widget.request.typeId);
      setState(() {
        _requestType = type;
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
        appBar: AppBar(title: Text('Request Details')),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Request Details'),
        actions: [
          if (_requestType != null)
            PopupMenuButton<String>(
              onSelected: (status) => _updateStatus(status),
              itemBuilder: (context) => _requestType!.statusWorkflow.map((status) {
                return PopupMenuItem(
                  value: status,
                  child: Text(status),
                );
              }).toList(),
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
                  Text('Request Information', style: Theme.of(context).textTheme.titleMedium),
                  SizedBox(height: 16),
                  _buildInfoRow('Type', widget.request.typeName),
                  _buildInfoRow('Status', widget.request.status),
                  _buildInfoRow('Submitted By', widget.request.submittedBy),
                  _buildInfoRow('Submitted At', _formatDate(widget.request.submittedAt)),
                  if (widget.request.updatedAt != null)
                    _buildInfoRow('Updated At', _formatDate(widget.request.updatedAt!)),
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
                  Text('Field Values', style: Theme.of(context).textTheme.titleMedium),
                  SizedBox(height: 16),
                  ...widget.request.fieldValues.entries.map((entry) {
                    final fieldName = _getFieldDisplayName(entry.key);
                    return _buildInfoRow(fieldName, entry.value.toString());
                  }).toList(),
                ],
              ),
            ),
          ),
          if (widget.request.adminComments != null) ...[
            SizedBox(height: 16),
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Admin Comments', style: Theme.of(context).textTheme.titleMedium),
                    SizedBox(height: 8),
                    Text(widget.request.adminComments!),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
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

  String _getFieldDisplayName(String fieldId) {
    if (_requestType == null) return fieldId;
    final field = _requestType!.fields.where((f) => f.id == fieldId).firstOrNull;
    return field?.name ?? fieldId;
  }

  Future<void> _updateStatus(String newStatus) async {
    final result = await _showStatusUpdateDialog(newStatus);
    if (result == null) return;

    setState(() => _updating = true);
    try {
      await widget.apiService.updateRequestStatus(
        widget.request.id,
        newStatus,
        adminComments: result['comment'],
        adminName: result['adminName'],
      );
      widget.onStatusUpdated();
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Request status updated successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating status: $e')),
      );
    } finally {
      setState(() => _updating = false);
    }
  }

  Future<Map<String, String>?> _showStatusUpdateDialog(String newStatus) async {
    final commentController = TextEditingController();
    final adminNames = await widget.apiService.getAdminNames();
    String selectedAdmin = adminNames.first;

    return showDialog<Map<String, String>>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text('Update Status to "$newStatus"'),
        content: StatefulBuilder(
          builder: (context, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Admin Name:', style: TextStyle(fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: selectedAdmin,
                decoration: InputDecoration(
                  border: OutlineInputBorder(),
                ),
                items: adminNames.map((name) {
                  return DropdownMenuItem(
                    value: name,
                    child: Text(name),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() => selectedAdmin = value!);
                },
              ),
              SizedBox(height: 16),
              Text('Comment (Required):', style: TextStyle(fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              TextField(
                controller: commentController,
                decoration: InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Enter reason for status change...',
                ),
                maxLines: 3,
                autofocus: true,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (commentController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Comment is required')),
                );
                return;
              }
              Navigator.pop(context, {
                'comment': commentController.text.trim(),
                'adminName': selectedAdmin,
              });
            },
            child: Text('Update Status'),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute}';
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

class AnalyticsTab extends StatefulWidget {
  final MockApiService apiService;

  AnalyticsTab({required this.apiService});

  @override
  _AnalyticsTabState createState() => _AnalyticsTabState();
}

class _AnalyticsTabState extends State<AnalyticsTab> {
  List<Request> _requests = [];
  List<RequestType> _requestTypes = [];
  List<User> _users = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final requests = await widget.apiService.getRequests();
      final types = await widget.apiService.getRequestTypes();
      final users = await widget.apiService.getUsers();
      setState(() {
        _requests = requests;
        _requestTypes = types;
        _users = users;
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

    final statusCounts = <String, int>{};
    final typeCounts = <String, int>{};

    for (final request in _requests) {
      statusCounts[request.status] = (statusCounts[request.status] ?? 0) + 1;
      typeCounts[request.typeName] = (typeCounts[request.typeName] ?? 0) + 1;
    }

    final activeUsers = _users.where((u) => u.status == UserStatus.active).length;
    final adminUsers = _users.where((u) => u.role == UserRole.admin).length;

    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Overview', style: Theme.of(context).textTheme.titleLarge),
                SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        'Total Requests',
                        _requests.length.toString(),
                        Icons.list_alt,
                        Colors.blue,
                      ),
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: _buildStatCard(
                        'Request Types',
                        _requestTypes.length.toString(),
                        Icons.category,
                        Colors.green,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        'Active Users',
                        activeUsers.toString(),
                        Icons.people,
                        Colors.purple,
                      ),
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: _buildStatCard(
                        'Admin Users',
                        adminUsers.toString(),
                        Icons.admin_panel_settings,
                        Colors.orange,
                      ),
                    ),
                  ],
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
                Text('Requests by Status', style: Theme.of(context).textTheme.titleLarge),
                SizedBox(height: 16),
                ...statusCounts.entries.map((entry) => ListTile(
                  title: Text(entry.key),
                  trailing: CircleAvatar(
                    child: Text(entry.value.toString()),
                  ),
                )).toList(),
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
                Text('Requests by Type', style: Theme.of(context).textTheme.titleLarge),
                SizedBox(height: 16),
                ...typeCounts.entries.map((entry) => ListTile(
                  title: Text(entry.key),
                  trailing: CircleAvatar(
                    child: Text(entry.value.toString()),
                  ),
                )).toList(),
              ],
            ),
          ),
        ),
      ],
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
}