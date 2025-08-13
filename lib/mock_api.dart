import 'dart:convert';

enum FieldType { text, number, dropdown, date }

class CustomField {
  final String id;
  final String name;
  final FieldType type;
  final List<String> options; // for dropdown
  final bool required;

  CustomField({
    required this.id,
    required this.name,
    required this.type,
    this.options = const [],
    this.required = true,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type.toString().split('.').last,
      'options': options,
      'required': required,
    };
  }

  static CustomField fromJson(Map<String, dynamic> json) {
    return CustomField(
      id: json['id'],
      name: json['name'],
      type: FieldType.values.firstWhere(
        (e) => e.toString().split('.').last == json['type'],
      ),
      options: List<String>.from(json['options']),
      required: json['required'],
    );
  }
}

class RequestType {
  final String id;
  final String name;
  final String description;
  final List<CustomField> fields;
  final List<String> statusWorkflow;

  RequestType({
    required this.id,
    required this.name,
    required this.description,
    required this.fields,
    required this.statusWorkflow,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'fields': fields.map((f) => f.toJson()).toList(),
      'statusWorkflow': statusWorkflow,
    };
  }

  static RequestType fromJson(Map<String, dynamic> json) {
    return RequestType(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      fields: (json['fields'] as List)
          .map((f) => CustomField.fromJson(f))
          .toList(),
      statusWorkflow: List<String>.from(json['statusWorkflow']),
    );
  }
}

class StatusChangeHistory {
  final String id;
  final String adminName;
  final String fromStatus;
  final String toStatus;
  final String comment;
  final DateTime timestamp;

  StatusChangeHistory({
    required this.id,
    required this.adminName,
    required this.fromStatus,
    required this.toStatus,
    required this.comment,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'adminName': adminName,
      'fromStatus': fromStatus,
      'toStatus': toStatus,
      'comment': comment,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  static StatusChangeHistory fromJson(Map<String, dynamic> json) {
    return StatusChangeHistory(
      id: json['id'],
      adminName: json['adminName'],
      fromStatus: json['fromStatus'],
      toStatus: json['toStatus'],
      comment: json['comment'],
      timestamp: DateTime.parse(json['timestamp']),
    );
  }
}

class Request {
  final String id;
  final String typeId;
  final String typeName;
  final Map<String, dynamic> fieldValues;
  final String status;
  final String submittedBy;
  final DateTime submittedAt;
  final DateTime? updatedAt;
  final String? adminComments;
  final List<StatusChangeHistory> statusHistory;

  Request({
    required this.id,
    required this.typeId,
    required this.typeName,
    required this.fieldValues,
    required this.status,
    required this.submittedBy,
    required this.submittedAt,
    this.updatedAt,
    this.adminComments,
    this.statusHistory = const [],
  });

  Request copyWith({
    String? status,
    DateTime? updatedAt,
    String? adminComments,
    List<StatusChangeHistory>? statusHistory,
  }) {
    return Request(
      id: this.id,
      typeId: this.typeId,
      typeName: this.typeName,
      fieldValues: this.fieldValues,
      status: status ?? this.status,
      submittedBy: this.submittedBy,
      submittedAt: this.submittedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      adminComments: adminComments ?? this.adminComments,
      statusHistory: statusHistory ?? this.statusHistory,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'typeId': typeId,
      'typeName': typeName,
      'fieldValues': fieldValues,
      'status': status,
      'submittedBy': submittedBy,
      'submittedAt': submittedAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'adminComments': adminComments,
      'statusHistory': statusHistory.map((h) => h.toJson()).toList(),
    };
  }

  static Request fromJson(Map<String, dynamic> json) {
    return Request(
      id: json['id'],
      typeId: json['typeId'],
      typeName: json['typeName'],
      fieldValues: json['fieldValues'],
      status: json['status'],
      submittedBy: json['submittedBy'],
      submittedAt: DateTime.parse(json['submittedAt']),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : null,
      adminComments: json['adminComments'],
      statusHistory: json['statusHistory'] != null
          ? (json['statusHistory'] as List)
              .map((h) => StatusChangeHistory.fromJson(h))
              .toList()
          : [],
    );
  }
}

// User Management Models
enum UserRole { user, admin }
enum UserStatus { active, inactive }

class Permission {
  final String id;
  final String name;
  final String description;

  Permission({
    required this.id,
    required this.name,
    required this.description,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
    };
  }

  static Permission fromJson(Map<String, dynamic> json) {
    return Permission(
      id: json['id'],
      name: json['name'],
      description: json['description'],
    );
  }
}

class UserProfileField {
  final String id;
  final String name;
  final String type; // 'text', 'dropdown', 'date'
  final List<String> options;
  final bool required;

  UserProfileField({
    required this.id,
    required this.name,
    required this.type,
    this.options = const [],
    this.required = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'options': options,
      'required': required,
    };
  }

  static UserProfileField fromJson(Map<String, dynamic> json) {
    return UserProfileField(
      id: json['id'],
      name: json['name'],
      type: json['type'],
      options: List<String>.from(json['options'] ?? []),
      required: json['required'] ?? false,
    );
  }
}

class ActivityLog {
  final String id;
  final String userId;
  final String userName;
  final String action;
  final String description;
  final DateTime timestamp;
  final String? ipAddress;

  ActivityLog({
    required this.id,
    required this.userId,
    required this.userName,
    required this.action,
    required this.description,
    required this.timestamp,
    this.ipAddress,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'action': action,
      'description': description,
      'timestamp': timestamp.toIso8601String(),
      'ipAddress': ipAddress,
    };
  }

  static ActivityLog fromJson(Map<String, dynamic> json) {
    return ActivityLog(
      id: json['id'],
      userId: json['userId'],
      userName: json['userName'],
      action: json['action'],
      description: json['description'],
      timestamp: DateTime.parse(json['timestamp']),
      ipAddress: json['ipAddress'],
    );
  }
}

class User {
  final String id;
  final String name;
  final String email;
  final UserRole role;
  final UserStatus status;
  final DateTime createdAt;
  final DateTime? lastLoginAt;
  final Map<String, dynamic> profileData;
  final List<String> permissions;
  final String? profileImageUrl;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.status,
    required this.createdAt,
    this.lastLoginAt,
    this.profileData = const {},
    this.permissions = const [],
    this.profileImageUrl,
  });

  User copyWith({
    String? name,
    String? email,
    UserRole? role,
    UserStatus? status,
    DateTime? lastLoginAt,
    Map<String, dynamic>? profileData,
    List<String>? permissions,
    String? profileImageUrl,
  }) {
    return User(
      id: this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      status: status ?? this.status,
      createdAt: this.createdAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      profileData: profileData ?? this.profileData,
      permissions: permissions ?? this.permissions,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role.toString().split('.').last,
      'status': status.toString().split('.').last,
      'createdAt': createdAt.toIso8601String(),
      'lastLoginAt': lastLoginAt?.toIso8601String(),
      'profileData': profileData,
      'permissions': permissions,
      'profileImageUrl': profileImageUrl,
    };
  }

  static User fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      role: UserRole.values.firstWhere(
        (e) => e.toString().split('.').last == json['role'],
      ),
      status: UserStatus.values.firstWhere(
        (e) => e.toString().split('.').last == json['status'],
      ),
      createdAt: DateTime.parse(json['createdAt']),
      lastLoginAt: json['lastLoginAt'] != null
          ? DateTime.parse(json['lastLoginAt'])
          : null,
      profileData: json['profileData'] ?? {},
      permissions: List<String>.from(json['permissions'] ?? []),
      profileImageUrl: json['profileImageUrl'],
    );
  }
}

class UserNotification {
  final String id;
  final String title;
  final String message;
  final DateTime createdAt;
  final List<String> targetUserIds;
  final String senderName;

  UserNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.createdAt,
    required this.targetUserIds,
    required this.senderName,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'message': message,
      'createdAt': createdAt.toIso8601String(),
      'targetUserIds': targetUserIds,
      'senderName': senderName,
    };
  }

  static UserNotification fromJson(Map<String, dynamic> json) {
    return UserNotification(
      id: json['id'],
      title: json['title'],
      message: json['message'],
      createdAt: DateTime.parse(json['createdAt']),
      targetUserIds: List<String>.from(json['targetUserIds']),
      senderName: json['senderName'],
    );
  }
}

class MockApiService {
  static final MockApiService _instance = MockApiService._internal();
  factory MockApiService() => _instance;
  MockApiService._internal() {
    _initializeSampleData();
  }

  // Mock admin names for demonstration
  final List<String> _adminNames = ['Admin Smith', 'Admin Johnson', 'Admin Davis', 'Admin Wilson'];

  // In-memory storage
  final List<RequestType> _requestTypes = [
    RequestType(
      id: '1',
      name: 'Leave Request',
      description: 'Request for time off',
      fields: [
        CustomField(
          id: 'start_date',
          name: 'Start Date',
          type: FieldType.date,
        ),
        CustomField(
          id: 'end_date',
          name: 'End Date',
          type: FieldType.date,
        ),
        CustomField(
          id: 'leave_type',
          name: 'Leave Type',
          type: FieldType.dropdown,
          options: ['Annual Leave', 'Sick Leave', 'Personal Leave'],
        ),
        CustomField(
          id: 'reason',
          name: 'Reason',
          type: FieldType.text,
        ),
      ],
      statusWorkflow: ['Pending', 'Manager Review', 'HR Review', 'Approved', 'Rejected'],
    ),
    RequestType(
      id: '2',
      name: 'Asset Request',
      description: 'Request for office equipment or supplies',
      fields: [
        CustomField(
          id: 'asset_type',
          name: 'Asset Type',
          type: FieldType.dropdown,
          options: ['Laptop', 'Monitor', 'Desk', 'Chair', 'Phone'],
        ),
        CustomField(
          id: 'quantity',
          name: 'Quantity',
          type: FieldType.number,
        ),
        CustomField(
          id: 'justification',
          name: 'Justification',
          type: FieldType.text,
        ),
      ],
      statusWorkflow: ['Pending', 'Budget Review', 'Procurement', 'Delivered', 'Rejected'],
    ),
  ];

  final List<Request> _requests = [];
  int _requestCounter = 0;
  int _typeCounter = 2;
  int _historyCounter = 0;

  // User Management Storage
  final List<User> _users = [
    User(
      id: '1',
      name: 'John Admin',
      email: 'admin@example.com',
      role: UserRole.admin,
      status: UserStatus.active,
      createdAt: DateTime.now().subtract(Duration(days: 30)),
      lastLoginAt: DateTime.now().subtract(Duration(hours: 2)),
      profileData: {
        'department': 'IT',
        'designation': 'System Administrator',
        'phone': '+1234567890',
      },
      permissions: ['manage_users', 'create_request_types', 'update_status', 'view_analytics'],
    ),
    User(
      id: '2',
      name: 'Jane User',
      email: 'user@example.com',
      role: UserRole.user,
      status: UserStatus.active,
      createdAt: DateTime.now().subtract(Duration(days: 15)),
      lastLoginAt: DateTime.now().subtract(Duration(days: 1)),
      profileData: {
        'department': 'HR',
        'designation': 'HR Assistant',
        'phone': '+1234567891',
      },
    ),
    User(
      id: '3',
      name: 'Mike Manager',
      email: 'manager@example.com',
      role: UserRole.admin,
      status: UserStatus.active,
      createdAt: DateTime.now().subtract(Duration(days: 45)),
      lastLoginAt: DateTime.now().subtract(Duration(hours: 5)),
      profileData: {
        'department': 'Operations',
        'designation': 'Operations Manager',
        'phone': '+1234567892',
      },
      permissions: ['update_status', 'view_analytics'],
    ),
  ];

  final List<UserProfileField> _profileFields = [
    UserProfileField(
      id: 'department',
      name: 'Department',
      type: 'dropdown',
      options: ['IT', 'HR', 'Finance', 'Operations', 'Marketing'],
      required: true,
    ),
    UserProfileField(
      id: 'designation',
      name: 'Designation',
      type: 'text',
      required: true,
    ),
    UserProfileField(
      id: 'phone',
      name: 'Phone Number',
      type: 'text',
      required: false,
    ),
    UserProfileField(
      id: 'join_date',
      name: 'Join Date',
      type: 'date',
      required: false,
    ),
  ];

  final List<Permission> _permissions = [
    Permission(
      id: 'manage_users',
      name: 'Manage Users',
      description: 'Create, edit, and delete users',
    ),
    Permission(
      id: 'create_request_types',
      name: 'Create Request Types',
      description: 'Create and edit request types',
    ),
    Permission(
      id: 'update_status',
      name: 'Update Status',
      description: 'Update request status',
    ),
    Permission(
      id: 'view_analytics',
      name: 'View Analytics',
      description: 'Access analytics and reports',
    ),
    Permission(
      id: 'send_notifications',
      name: 'Send Notifications',
      description: 'Send notifications to users',
    ),
  ];

  final List<ActivityLog> _activityLogs = [];
  final List<UserNotification> _notifications = [];

  int _userCounter = 3;
  int _profileFieldCounter = 4;
  int _activityCounter = 0;
  int _notificationCounter = 0;

  void _initializeSampleData() {
    // Add some sample activity logs
    _activityLogs.addAll([
      ActivityLog(
        id: '1',
        userId: '1',
        userName: 'John Admin',
        action: 'login',
        description: 'Admin logged in',
        timestamp: DateTime.now().subtract(Duration(hours: 2)),
        ipAddress: '192.168.1.100',
      ),
      ActivityLog(
        id: '2',
        userId: '2',
        userName: 'Jane User',
        action: 'request_created',
        description: 'Created a new leave request',
        timestamp: DateTime.now().subtract(Duration(hours: 5)),
        ipAddress: '192.168.1.101',
      ),
      ActivityLog(
        id: '3',
        userId: '3',
        userName: 'Mike Manager',
        action: 'status_changed',
        description: 'Changed request status from Pending to Approved',
        timestamp: DateTime.now().subtract(Duration(hours: 8)),
        ipAddress: '192.168.1.102',
      ),
    ]);
    _activityCounter = 3;

    // Add some sample notifications
    _notifications.addAll([
      UserNotification(
        id: '1',
        title: 'System Maintenance',
        message: 'The system will be down for maintenance on Sunday from 2 AM to 4 AM.',
        createdAt: DateTime.now().subtract(Duration(days: 1)),
        targetUserIds: _users.map((u) => u.id).toList(),
        senderName: 'John Admin',
      ),
      UserNotification(
        id: '2',
        title: 'New Request Type Available',
        message: 'A new request type "Equipment Maintenance" has been added.',
        createdAt: DateTime.now().subtract(Duration(hours: 12)),
        targetUserIds: _users.where((u) => u.role == UserRole.user).map((u) => u.id).toList(),
        senderName: 'John Admin',
      ),
    ]);
    _notificationCounter = 2;
  }

  void _logActivity(String userId, String action, String description, {String? ipAddress}) {
    final user = _users.where((u) => u.id == userId).firstOrNull;
    if (user != null) {
      _activityLogs.add(ActivityLog(
        id: (++_activityCounter).toString(),
        userId: userId,
        userName: user.name,
        action: action,
        description: description,
        timestamp: DateTime.now(),
        ipAddress: ipAddress ?? '192.168.1.${100 + _activityCounter % 50}',
      ));
    }
  }

  // Request Types CRUD
  Future<List<RequestType>> getRequestTypes() async {
    await Future.delayed(Duration(milliseconds: 500));
    return List.from(_requestTypes);
  }

  Future<RequestType> createRequestType(RequestType requestType) async {
    await Future.delayed(Duration(milliseconds: 500));
    final newType = RequestType(
      id: (++_typeCounter).toString(),
      name: requestType.name,
      description: requestType.description,
      fields: requestType.fields,
      statusWorkflow: requestType.statusWorkflow,
    );
    _requestTypes.add(newType);
    return newType;
  }

  Future<RequestType> updateRequestType(RequestType requestType) async {
    await Future.delayed(Duration(milliseconds: 500));
    final index = _requestTypes.indexWhere((t) => t.id == requestType.id);
    if (index != -1) {
      _requestTypes[index] = requestType;
      return requestType;
    }
    throw Exception('Request type not found');
  }

  Future<void> deleteRequestType(String typeId) async {
    await Future.delayed(Duration(milliseconds: 500));
    _requestTypes.removeWhere((t) => t.id == typeId);
    _requests.removeWhere((r) => r.typeId == typeId);
  }

  // Requests CRUD
  Future<List<Request>> getRequests({String? userId}) async {
    await Future.delayed(Duration(milliseconds: 500));
    if (userId != null) {
      return _requests.where((r) => r.submittedBy == userId).toList();
    }
    return List.from(_requests);
  }

  Future<Request> createRequest(Request request) async {
    await Future.delayed(Duration(milliseconds: 500));
    final newRequest = Request(
      id: (++_requestCounter).toString(),
      typeId: request.typeId,
      typeName: request.typeName,
      fieldValues: request.fieldValues,
      status: request.status,
      submittedBy: request.submittedBy,
      submittedAt: DateTime.now(),
    );
    _requests.add(newRequest);
    
    // Log activity
    _logActivity(request.submittedBy, 'request_created', 'Created a new ${request.typeName}');
    
    return newRequest;
  }

  Future<Request> updateRequestStatus(
    String requestId,
    String newStatus, {
    String? adminComments,
    String? adminName,
  }) async {
    await Future.delayed(Duration(milliseconds: 500));
    final index = _requests.indexWhere((r) => r.id == requestId);
    if (index != -1) {
      final currentRequest = _requests[index];
      final currentTime = DateTime.now();
      
      // Use a random admin name if none provided (for demo purposes)
      final selectedAdminName = adminName ?? _adminNames[DateTime.now().millisecond % _adminNames.length];
      
      // Create status change history entry
      final historyEntry = StatusChangeHistory(
        id: (++_historyCounter).toString(),
        adminName: selectedAdminName,
        fromStatus: currentRequest.status,
        toStatus: newStatus,
        comment: adminComments ?? 'Status updated',
        timestamp: currentTime,
      );
      
      // Create new status history list
      final newStatusHistory = List<StatusChangeHistory>.from(currentRequest.statusHistory);
      newStatusHistory.add(historyEntry);
      
      _requests[index] = currentRequest.copyWith(
        status: newStatus,
        updatedAt: currentTime,
        adminComments: adminComments,
        statusHistory: newStatusHistory,
      );

      // Log activity
      final admin = _users.where((u) => u.name == selectedAdminName).firstOrNull;
      if (admin != null) {
        _logActivity(admin.id, 'status_changed', 
          'Changed ${currentRequest.typeName} status from ${currentRequest.status} to $newStatus');
      }
      
      return _requests[index];
    }
    throw Exception('Request not found');
  }

  // Get admin names for UI dropdown
  Future<List<String>> getAdminNames() async {
    await Future.delayed(Duration(milliseconds: 200));
    return List.from(_adminNames);
  }

  Future<RequestType?> getRequestTypeById(String typeId) async {
    await Future.delayed(Duration(milliseconds: 200));
    try {
      return _requestTypes.firstWhere((t) => t.id == typeId);
    } catch (e) {
      return null;
    }
  }

  // User Management Methods
  Future<List<User>> getUsers() async {
    await Future.delayed(Duration(milliseconds: 500));
    return List.from(_users);
  }

  Future<User> createUser(User user) async {
    await Future.delayed(Duration(milliseconds: 500));
    final newUser = User(
      id: (++_userCounter).toString(),
      name: user.name,
      email: user.email,
      role: user.role,
      status: user.status,
      createdAt: DateTime.now(),
      profileData: user.profileData,
      permissions: user.permissions,
    );
    _users.add(newUser);
    
    // Log activity
    _logActivity('1', 'user_created', 'Created new user: ${user.name}'); // Assuming admin with ID 1
    
    return newUser;
  }

  Future<User> updateUser(User user) async {
    await Future.delayed(Duration(milliseconds: 500));
    final index = _users.indexWhere((u) => u.id == user.id);
    if (index != -1) {
      _users[index] = user;
      
      // Log activity
      _logActivity('1', 'user_updated', 'Updated user: ${user.name}');
      
      return user;
    }
    throw Exception('User not found');
  }

  Future<void> deleteUser(String userId) async {
    await Future.delayed(Duration(milliseconds: 500));
    final user = _users.where((u) => u.id == userId).firstOrNull;
    if (user != null) {
      _users.removeWhere((u) => u.id == userId);
      
      // Log activity
      _logActivity('1', 'user_deleted', 'Deleted user: ${user.name}');
    }
  }

  Future<User> updateUserStatus(String userId, UserStatus status) async {
    await Future.delayed(Duration(milliseconds: 300));
    final index = _users.indexWhere((u) => u.id == userId);
    if (index != -1) {
      _users[index] = _users[index].copyWith(status: status);
      
      // Log activity
      _logActivity('1', 'user_status_changed', 
        'Changed user status to ${status.toString().split('.').last}: ${_users[index].name}');
      
      return _users[index];
    }
    throw Exception('User not found');
  }

  Future<User> updateUserPermissions(String userId, List<String> permissions) async {
    await Future.delayed(Duration(milliseconds: 300));
    final index = _users.indexWhere((u) => u.id == userId);
    if (index != -1) {
      _users[index] = _users[index].copyWith(permissions: permissions);
      
      // Log activity
      _logActivity('1', 'permissions_updated', 'Updated permissions for: ${_users[index].name}');
      
      return _users[index];
    }
    throw Exception('User not found');
  }

  // Profile Fields Management
  Future<List<UserProfileField>> getProfileFields() async {
    await Future.delayed(Duration(milliseconds: 300));
    return List.from(_profileFields);
  }

  Future<UserProfileField> createProfileField(UserProfileField field) async {
    await Future.delayed(Duration(milliseconds: 300));
    final newField = UserProfileField(
      id: (++_profileFieldCounter).toString(),
      name: field.name,
      type: field.type,
      options: field.options,
      required: field.required,
    );
    _profileFields.add(newField);
    
    // Log activity
    _logActivity('1', 'profile_field_created', 'Created profile field: ${field.name}');
    
    return newField;
  }

  Future<UserProfileField> updateProfileField(UserProfileField field) async {
    await Future.delayed(Duration(milliseconds: 300));
    final index = _profileFields.indexWhere((f) => f.id == field.id);
    if (index != -1) {
      _profileFields[index] = field;
      
      // Log activity
      _logActivity('1', 'profile_field_updated', 'Updated profile field: ${field.name}');
      
      return field;
    }
    throw Exception('Profile field not found');
  }

  Future<void> deleteProfileField(String fieldId) async {
    await Future.delayed(Duration(milliseconds: 300));
    final field = _profileFields.where((f) => f.id == fieldId).firstOrNull;
    if (field != null) {
      _profileFields.removeWhere((f) => f.id == fieldId);
      
      // Log activity
      _logActivity('1', 'profile_field_deleted', 'Deleted profile field: ${field.name}');
    }
  }

  // Permissions Management
  Future<List<Permission>> getPermissions() async {
    await Future.delayed(Duration(milliseconds: 300));
    return List.from(_permissions);
  }

  // Activity Logs
  Future<List<ActivityLog>> getAllActivityLogs() async {
    await Future.delayed(Duration(milliseconds: 300));
    return List.from(_activityLogs.reversed);
  }

  Future<List<ActivityLog>> getUserActivityLogs(String userId) async {
    await Future.delayed(Duration(milliseconds: 300));
    return _activityLogs.where((log) => log.userId == userId).toList().reversed.toList();
  }

  // Notifications
  Future<List<UserNotification>> getNotifications() async {
    await Future.delayed(Duration(milliseconds: 300));
    return List.from(_notifications.reversed);
  }

  Future<UserNotification> sendNotification(UserNotification notification) async {
    await Future.delayed(Duration(milliseconds: 500));
    final newNotification = UserNotification(
      id: (++_notificationCounter).toString(),
      title: notification.title,
      message: notification.message,
      createdAt: DateTime.now(),
      targetUserIds: notification.targetUserIds,
      senderName: notification.senderName,
    );
    _notifications.add(newNotification);
    
    // Log activity
    _logActivity('1', 'notification_sent', 'Sent notification: ${notification.title}');
    
    return newNotification;
  }

  Future<void> deleteNotification(String notificationId) async {
    await Future.delayed(Duration(milliseconds: 300));
    final notification = _notifications.where((n) => n.id == notificationId).firstOrNull;
    if (notification != null) {
      _notifications.removeWhere((n) => n.id == notificationId);
      
      // Log activity
      _logActivity('1', 'notification_deleted', 'Deleted notification: ${notification.title}');
    }
  }

  // User login simulation (for activity logging)
  Future<User?> loginUser(String email, String password) async {
    await Future.delayed(Duration(milliseconds: 500));
    final user = _users.where((u) => u.email == email && u.status == UserStatus.active).firstOrNull;
    if (user != null) {
      // Update last login
      final index = _users.indexWhere((u) => u.id == user.id);
      _users[index] = user.copyWith(lastLoginAt: DateTime.now());
      
      // Log activity
      _logActivity(user.id, 'login', 'User logged in');
      
      return _users[index];
    }
    return null;
  }

  // User logout simulation
  Future<void> logoutUser(String userId) async {
    await Future.delayed(Duration(milliseconds: 200));
    _logActivity(userId, 'logout', 'User logged out');
  }
}