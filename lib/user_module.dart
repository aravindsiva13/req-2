import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'mock_api.dart';

class UserDashboard extends StatefulWidget {
  @override
  _UserDashboardState createState() => _UserDashboardState();
}

class _UserDashboardState extends State<UserDashboard>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final MockApiService _apiService = MockApiService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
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
        title: Text('User Dashboard'),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(icon: Icon(Icons.add_circle_outline), text: 'New Request'),
            Tab(icon: Icon(Icons.track_changes), text: 'My Requests'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          NewRequestTab(apiService: _apiService),
          MyRequestsTab(apiService: _apiService),
        ],
      ),
    );
  }
}

class NewRequestTab extends StatefulWidget {
  final MockApiService apiService;

  NewRequestTab({required this.apiService});

  @override
  _NewRequestTabState createState() => _NewRequestTabState();
}

class _NewRequestTabState extends State<NewRequestTab> {
  List<RequestType> _requestTypes = [];
  RequestType? _selectedRequestType;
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

    if (_requestTypes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inbox,
              size: 64,
              color: Colors.grey,
            ),
            SizedBox(height: 16),
            Text(
              'No request types available',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'Contact admin to create request types',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    if (_selectedRequestType == null) {
      return _buildRequestTypeSelection();
    }

    return DynamicRequestForm(
      requestType: _selectedRequestType!,
      apiService: widget.apiService,
      onSubmitted: () {
        setState(() => _selectedRequestType = null);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Request submitted successfully!')),
        );
      },
      onCancel: () {
        setState(() => _selectedRequestType = null);
      },
    );
  }

  Widget _buildRequestTypeSelection() {
    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        Text(
          'Select Request Type',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        SizedBox(height: 16),
        ..._requestTypes.map((type) => Card(
          margin: EdgeInsets.only(bottom: 16),
          child: ListTile(
            title: Text(type.name),
            subtitle: Text(type.description),
            trailing: Icon(Icons.arrow_forward_ios),
            onTap: () {
              setState(() => _selectedRequestType = type);
            },
          ),
        )).toList(),
      ],
    );
  }
}

class DynamicRequestForm extends StatefulWidget {
  final RequestType requestType;
  final MockApiService apiService;
  final VoidCallback onSubmitted;
  final VoidCallback onCancel;

  DynamicRequestForm({
    required this.requestType,
    required this.apiService,
    required this.onSubmitted,
    required this.onCancel,
  });

  @override
  _DynamicRequestFormState createState() => _DynamicRequestFormState();
}

class _DynamicRequestFormState extends State<DynamicRequestForm> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, dynamic> _fieldValues = {};
  final Map<String, TextEditingController> _controllers = {};
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    // Initialize controllers for text and number fields
    for (final field in widget.requestType.fields) {
      if (field.type == FieldType.text || field.type == FieldType.number) {
        _controllers[field.id] = TextEditingController();
      }
    }
  }

  @override
  void dispose() {
    _controllers.values.forEach((controller) => controller.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.requestType.name),
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: widget.onCancel,
        ),
        actions: [
          TextButton(
            onPressed: _submitting ? null : _submitRequest,
            child: _submitting
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text('SUBMIT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
                    Text(
                      'Request Information',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    SizedBox(height: 8),
                    Text(widget.requestType.description),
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
                    Text(
                      'Fill in the details',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    SizedBox(height: 16),
                    ...widget.requestType.fields.map((field) =>
                        _buildDynamicField(field)).toList(),
                  ],
                ),
              ),
            ),
            SizedBox(height: 24),
            // Add a prominent submit button at the bottom as well
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _submitting ? null : _submitRequest,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
                child: _submitting
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(width: 12),
                          Text('Submitting...'),
                        ],
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.send),
                          SizedBox(width: 8),
                          Text('Submit Request', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ],
                      ),
              ),
            ),
            SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildDynamicField(CustomField field) {
    Widget fieldWidget;

    switch (field.type) {
      case FieldType.text:
        fieldWidget = TextFormField(
          controller: _controllers[field.id],
          decoration: InputDecoration(
            labelText: field.name + (field.required ? ' *' : ''),
            border: OutlineInputBorder(),
          ),
          validator: field.required
              ? (value) => value?.isEmpty == true ? '${field.name} is required' : null
              : null,
          onChanged: (value) => _fieldValues[field.id] = value,
        );
        break;

      case FieldType.number:
        fieldWidget = TextFormField(
          controller: _controllers[field.id],
          decoration: InputDecoration(
            labelText: field.name + (field.required ? ' *' : ''),
            border: OutlineInputBorder(),
          ),
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          validator: field.required
              ? (value) {
                  if (value?.isEmpty == true) return '${field.name} is required';
                  if (int.tryParse(value!) == null) return 'Please enter a valid number';
                  return null;
                }
              : (value) {
                  if (value?.isNotEmpty == true && int.tryParse(value!) == null) {
                    return 'Please enter a valid number';
                  }
                  return null;
                },
          onChanged: (value) {
            final intValue = int.tryParse(value);
            _fieldValues[field.id] = intValue ?? value;
          },
        );
        break;

      case FieldType.dropdown:
        fieldWidget = DropdownButtonFormField<String>(
          decoration: InputDecoration(
            labelText: field.name + (field.required ? ' *' : ''),
            border: OutlineInputBorder(),
          ),
          items: field.options.map((option) {
            return DropdownMenuItem(
              value: option,
              child: Text(option),
            );
          }).toList(),
          validator: field.required
              ? (value) => value == null ? 'Please select ${field.name}' : null
              : null,
          onChanged: (value) => _fieldValues[field.id] = value,
        );
        break;

      case FieldType.date:
        fieldWidget = TextFormField(
          decoration: InputDecoration(
            labelText: field.name + (field.required ? ' *' : ''),
            border: OutlineInputBorder(),
            suffixIcon: Icon(Icons.calendar_today),
          ),
          readOnly: true,
          validator: field.required
              ? (value) => value?.isEmpty == true ? 'Please select ${field.name}' : null
              : null,
          onTap: () => _selectDate(field),
          controller: TextEditingController(
            text: _fieldValues[field.id] != null
                ? _formatDate(_fieldValues[field.id])
                : '',
          ),
        );
        break;
    }

    return Padding(
      padding: EdgeInsets.only(bottom: 16),
      child: fieldWidget,
    );
  }

  Future<void> _selectDate(CustomField field) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(Duration(days: 365)),
    );

    if (picked != null) {
      setState(() {
        _fieldValues[field.id] = picked;
      });
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  Future<void> _submitRequest() async {
    if (!_formKey.currentState!.validate()) return;

    // Check if all required fields are filled
    for (final field in widget.requestType.fields) {
      if (field.required && (_fieldValues[field.id] == null || 
          (_fieldValues[field.id] is String && _fieldValues[field.id].isEmpty))) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please fill in all required fields')),
        );
        return;
      }
    }

    setState(() => _submitting = true);
    try {
      final request = Request(
        id: '',
        typeId: widget.requestType.id,
        typeName: widget.requestType.name,
        fieldValues: Map<String, dynamic>.from(_fieldValues),
        status: widget.requestType.statusWorkflow.first,
        submittedBy: 'current_user', // In a real app, this would be the logged-in user
        submittedAt: DateTime.now(),
      );

      await widget.apiService.createRequest(request);
      widget.onSubmitted();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error submitting request: $e')),
      );
    } finally {
      setState(() => _submitting = false);
    }
  }
}

class MyRequestsTab extends StatefulWidget {
  final MockApiService apiService;

  MyRequestsTab({required this.apiService});

  @override
  _MyRequestsTabState createState() => _MyRequestsTabState();
}

class _MyRequestsTabState extends State<MyRequestsTab> {
  List<Request> _requests = [];
  bool _loading = true;
  String _selectedFilter = 'All';

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    setState(() => _loading = true);
    try {
      final requests = await widget.apiService.getRequests(userId: 'current_user');
      setState(() {
        _requests = requests;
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

    if (_requests.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inbox,
              size: 64,
              color: Colors.grey,
            ),
            SizedBox(height: 16),
            Text(
              'No requests found',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'Submit your first request to see it here',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    final uniqueStatuses = _requests.map((r) => r.status).toSet().toList();
    uniqueStatuses.insert(0, 'All');

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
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
              SizedBox(width: 16),
              IconButton(
                onPressed: _loadRequests,
                icon: Icon(Icons.refresh),
                tooltip: 'Refresh',
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadRequests,
            child: ListView.builder(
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
                        SizedBox(height: 4),
                        _buildStatusChip(request.status),
                        SizedBox(height: 4),
                        Text('Submitted: ${_formatDate(request.submittedAt)}'),
                        if (request.updatedAt != null)
                          Text('Updated: ${_formatDate(request.updatedAt!)}'),
                      ],
                    ),
                    trailing: Icon(Icons.arrow_forward_ios),
                    onTap: () => _viewRequestDetails(request),
                  ),
                );
              },
            ),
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

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  void _viewRequestDetails(Request request) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => UserRequestDetailsScreen(
          request: request,
          apiService: widget.apiService,
          onRefresh: _loadRequests,
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

class UserRequestDetailsScreen extends StatefulWidget {
  final Request request;
  final MockApiService apiService;
  final VoidCallback onRefresh;

  UserRequestDetailsScreen({
    required this.request,
    required this.apiService,
    required this.onRefresh,
  });

  @override
  _UserRequestDetailsScreenState createState() => _UserRequestDetailsScreenState();
}

class _UserRequestDetailsScreenState extends State<UserRequestDetailsScreen> {
  RequestType? _requestType;
  Request? _currentRequest;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _currentRequest = widget.request;
    _loadRequestType();
  }

  Future<void> _loadRequestType() async {
    setState(() => _loading = true);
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

  Future<void> _refreshRequest() async {
    try {
      final requests = await widget.apiService.getRequests(userId: 'current_user');
      final updatedRequest = requests.where((r) => r.id == widget.request.id).firstOrNull;
      if (updatedRequest != null) {
        setState(() => _currentRequest = updatedRequest);
      }
    } catch (e) {
      // Handle error silently for refresh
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
          IconButton(
            onPressed: () {
              _refreshRequest();
              widget.onRefresh();
            },
            icon: Icon(Icons.refresh),
            tooltip: 'Refresh Status',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await _refreshRequest();
          widget.onRefresh();
        },
        child: ListView(
          padding: EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Request Information',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        _buildStatusChip(_currentRequest!.status),
                      ],
                    ),
                    SizedBox(height: 16),
                    _buildInfoRow('Type', _currentRequest!.typeName),
                    _buildInfoRow('Submitted At', _formatDateTime(_currentRequest!.submittedAt)),
                    if (_currentRequest!.updatedAt != null)
                      _buildInfoRow('Updated At', _formatDateTime(_currentRequest!.updatedAt!)),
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
                    ..._currentRequest!.fieldValues.entries.map((entry) {
                      final fieldName = _getFieldDisplayName(entry.key);
                      return _buildInfoRow(fieldName, _formatFieldValue(entry.key, entry.value));
                    }).toList(),
                  ],
                ),
              ),
            ),
            if (_requestType != null) ...[
              SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Status Progress', style: Theme.of(context).textTheme.titleMedium),
                      SizedBox(height: 16),
                      _buildStatusProgress(),
                    ],
                  ),
                ),
              ),
            ],
            if (_currentRequest!.statusHistory.isNotEmpty) ...[
              SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Status Change History', style: Theme.of(context).textTheme.titleMedium),
                      SizedBox(height: 16),
                      ..._currentRequest!.statusHistory.reversed.map((history) => Container(
                        margin: EdgeInsets.only(bottom: 12),
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.blue.shade100),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.admin_panel_settings, size: 16, color: Colors.blue),
                                SizedBox(width: 4),
                                Text(
                                  history.adminName,
                                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue),
                                ),
                                Spacer(),
                                Text(
                                  _formatDateTime(history.timestamp),
                                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                ),
                              ],
                            ),
                            SizedBox(height: 8),
                            Row(
                              children: [
                                Container(
                                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.shade100,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    history.fromStatus,
                                    style: TextStyle(fontSize: 12, color: Colors.orange.shade700),
                                  ),
                                ),
                                Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 8),
                                  child: Icon(Icons.arrow_forward, size: 16, color: Colors.grey),
                                ),
                                Container(
                                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.green.shade100,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    history.toStatus,
                                    style: TextStyle(fontSize: 12, color: Colors.green.shade700),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                history.comment,
                                style: TextStyle(fontStyle: FontStyle.italic),
                              ),
                            ),
                          ],
                        ),
                      )).toList(),
                    ],
                  ),
                ),
              ),
            ],
            if (_currentRequest!.adminComments != null) ...[
              SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Latest Admin Comments', style: Theme.of(context).textTheme.titleMedium),
                      SizedBox(height: 8),
                      Text(_currentRequest!.adminComments!),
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

  Widget _buildStatusProgress() {
    if (_requestType == null) return SizedBox.shrink();

    final currentIndex = _requestType!.statusWorkflow.indexOf(_currentRequest!.status);
    
    return Column(
      children: _requestType!.statusWorkflow.asMap().entries.map((entry) {
        final index = entry.key;
        final status = entry.value;
        final isActive = index <= currentIndex;
        final isCurrent = index == currentIndex;

        return Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isActive 
                    ? (isCurrent ? Colors.blue : Colors.green)
                    : Colors.grey.shade300,
              ),
              child: Icon(
                isActive ? Icons.check : Icons.circle,
                color: Colors.white,
                size: 16,
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                status,
                style: TextStyle(
                  fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                  color: isActive ? Colors.black : Colors.grey,
                ),
              ),
            ),
          ],
        );
      }).toList(),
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

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  String _getFieldDisplayName(String fieldId) {
    if (_requestType == null) return fieldId;
    final field = _requestType!.fields.where((f) => f.id == fieldId).firstOrNull;
    return field?.name ?? fieldId;
  }

  String _formatFieldValue(String fieldId, dynamic value) {
    if (_requestType == null) return value.toString();
    
    final field = _requestType!.fields.where((f) => f.id == fieldId).firstOrNull;
    if (field?.type == FieldType.date && value is DateTime) {
      return _formatDate(value);
    }
    return value.toString();
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _formatDateTime(DateTime date) {
    return '${date.day}/${date.month}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}