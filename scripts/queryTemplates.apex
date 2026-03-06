// Query existing templates to understand the structure
List<AI_Prompt_Template__c> templates = [
    SELECT Id, Name, Category__c, Active__c, Model__c,
           Max_Tokens__c, Temperature__c, Response_Format__c,
           Data_Detail_Level__c, Expected_Cost_Per_Call__c,
           System_Prompt__c, User_Prompt__c
    FROM AI_Prompt_Template__c
    LIMIT 10
];

System.debug('=== FOUND ' + templates.size() + ' TEMPLATES ===');

for (AI_Prompt_Template__c t : templates) {
    System.debug('---');
    System.debug('ID: ' + t.Id);
    System.debug('Name: ' + t.Name);
    System.debug('Category: ' + t.Category__c);
    System.debug('Active: ' + t.Active__c);
    System.debug('Model: ' + t.Model__c);
    System.debug('---');
}

// Describe the object to see all fields
Schema.SObjectType objType = Schema.getGlobalDescribe().get('AI_Prompt_Template__c');
Schema.DescribeSObjectResult objDescribe = objType.getDescribe();
Map<String, Schema.SObjectField> fields = objDescribe.fields.getMap();

System.debug('=== ALL FIELDS ON AI_Prompt_Template__c ===');
for (String fieldName : fields.keySet()) {
    System.debug(fieldName);
}
