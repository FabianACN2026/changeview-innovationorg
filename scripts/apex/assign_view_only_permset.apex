// Assign Loan Momentum View Only permission set to all standard active users
Id viewOnlyPSId = [SELECT Id FROM PermissionSet WHERE Name = 'Loan_Momentum_View_Only' LIMIT 1].Id;

// Get all users who already have this permission set
Set<Id> usersWithPS = new Set<Id>();
for (PermissionSetAssignment psa : [SELECT AssigneeId FROM PermissionSetAssignment WHERE PermissionSetId = :viewOnlyPSId]) {
    usersWithPS.add(psa.AssigneeId);
}

// Get all standard active users
List<User> users = [
    SELECT Id, Name
    FROM User
    WHERE IsActive = true
    AND UserType = 'Standard'
    AND (NOT Username LIKE '%autoproc%')
    AND (NOT Username LIKE '%cloud@%')
    AND (NOT Username LIKE '%insightssecurity%')
    AND (NOT Username LIKE '%integration@%')
    AND (NOT Username LIKE '%guest%')
];

// Create permission set assignments
List<PermissionSetAssignment> newAssignments = new List<PermissionSetAssignment>();
for (User u : users) {
    if (!usersWithPS.contains(u.Id)) {
        newAssignments.add(new PermissionSetAssignment(
            PermissionSetId = viewOnlyPSId,
            AssigneeId = u.Id
        ));
    }
}

System.debug('Total users: ' + users.size());
System.debug('Users already assigned: ' + usersWithPS.size());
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
}
