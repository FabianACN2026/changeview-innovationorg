// Rollback: Delete all Loan Momentum permission set assignments
Id viewOnlyPSId = [SELECT Id FROM PermissionSet WHERE Name = 'Loan_Momentum_View_Only' LIMIT 1].Id;
Id configPSId = [SELECT Id FROM PermissionSet WHERE Name = 'Loan_Momentum_Configuration' LIMIT 1].Id;

// Get all assignments for these permission sets
List<PermissionSetAssignment> assignmentsToDelete = [
    SELECT Id
    FROM PermissionSetAssignment
    WHERE PermissionSetId = :viewOnlyPSId
    OR PermissionSetId = :configPSId
];

System.debug('Assignments to delete: ' + assignmentsToDelete.size());

if (!assignmentsToDelete.isEmpty()) {
    Database.DeleteResult[] results = Database.delete(assignmentsToDelete, false);
    Integer successCount = 0;
    Integer failCount = 0;
    for (Database.DeleteResult dr : results) {
        if (dr.isSuccess()) {
            successCount++;
        } else {
            failCount++;
            for (Database.Error err : dr.getErrors()) {
                System.debug('Error: ' + err.getMessage());
            }
        }
    }
    System.debug('Successfully deleted: ' + successCount);
    System.debug('Failed: ' + failCount);
}
