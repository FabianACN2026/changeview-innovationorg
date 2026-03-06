// Assign Loan Momentum Configuration permission set to System Administrators
Id configPSId = [SELECT Id FROM PermissionSet WHERE Name = 'Loan_Momentum_Configuration' LIMIT 1].Id;

// Get all users who already have this permission set
Set<Id> usersWithPS = new Set<Id>();
for (PermissionSetAssignment psa : [SELECT AssigneeId FROM PermissionSetAssignment WHERE PermissionSetId = :configPSId]) {
    usersWithPS.add(psa.AssigneeId);
}

// Get System Administrator users (typically have Salesforce license)
List<User> admins = [
    SELECT Id, Name, Profile.Name
    FROM User
    WHERE IsActive = true
    AND Profile.Name = 'System Administrator'
];

// Create permission set assignments
List<PermissionSetAssignment> newAssignments = new List<PermissionSetAssignment>();
for (User u : admins) {
    if (!usersWithPS.contains(u.Id)) {
        newAssignments.add(new PermissionSetAssignment(
            PermissionSetId = configPSId,
            AssigneeId = u.Id
        ));
    }
}

System.debug('Total admins: ' + admins.size());
System.debug('Admins already assigned: ' + usersWithPS.size());
System.debug('New assignments to create: ' + newAssignments.size());

if (!newAssignments.isEmpty()) {
    Database.SaveResult[] results = Database.insert(newAssignments, false);
    Integer successCount = 0;
    Integer failCount = 0;
    for (Database.SaveResult sr : results) {
        if (sr.isSuccess()) {
            successCount++;
        } else {
            failCount++;
            for (Database.Error err : sr.getErrors()) {
                System.debug('Error: ' + err.getMessage());
            }
        }
    }
    System.debug('Successfully assigned: ' + successCount);
    System.debug('Failed: ' + failCount);
} else {
    System.debug('No new assignments needed');
}
