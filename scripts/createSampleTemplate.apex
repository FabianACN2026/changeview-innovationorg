// Create a sample Risk Analysis template that works with loan comparison cache data

AI_Prompt_Template__c template = new AI_Prompt_Template__c();
template.Name = 'Risk Analysis';
template.Template_Type__c = 'Risk Analysis';
template.Active__c = true;
template.Model__c = 'gpt-4-turbo';
template.Max_Tokens__c = 2000;
template.Temperature__c = 0.3;
template.Response_Format__c = 'JSON';
template.Data_Detail_Level__c = 'STRUCTURED';
template.Expected_Cost_Per_Call__c = 0.05;

template.System_Prompt__c = 'You are an expert financial risk analyst specializing in commercial loan portfolios. Analyze the provided loan comparison data and identify key risks, patterns, and recommendations. Your response must be valid JSON.';

String userPrompt = 'Analyze the following loan comparison data and provide a comprehensive risk analysis:\n\n';
userPrompt += '{{PRODUCT_PACKAGE_DATA}}\n\n';
userPrompt += 'Please provide your analysis in the following JSON format:\n';
userPrompt += '{\n';
userPrompt += '  "overall_risk_score": "LOW|MEDIUM|HIGH",\n';
userPrompt += '  "key_findings": [\n';
userPrompt += '    "Finding 1",\n';
userPrompt += '    "Finding 2",\n';
userPrompt += '    "Finding 3"\n';
userPrompt += '  ],\n';
userPrompt += '  "risk_factors": [\n';
userPrompt += '    {\n';
userPrompt += '      "category": "Credit Risk|Market Risk|Operational Risk",\n';
userPrompt += '      "severity": "LOW|MEDIUM|HIGH",\n';
userPrompt += '      "description": "Detailed description",\n';
userPrompt += '      "affected_loans_count": 0\n';
userPrompt += '    }\n';
userPrompt += '  ],\n';
userPrompt += '  "recommendations": [\n';
userPrompt += '    "Recommendation 1",\n';
userPrompt += '    "Recommendation 2"\n';
userPrompt += '  ],\n';
userPrompt += '  "portfolio_metrics": {\n';
userPrompt += '    "total_loans": 0,\n';
userPrompt += '    "average_ltv": 0.0,\n';
userPrompt += '    "average_dscr": 0.0,\n';
userPrompt += '    "high_risk_loans": 0\n';
userPrompt += '  }\n';
userPrompt += '}\n\n';
userPrompt += 'Focus on:\n';
userPrompt += '- LTV (Loan-to-Value) ratios above 80%\n';
userPrompt += '- DSCR (Debt Service Coverage Ratio) below 1.25\n';
userPrompt += '- Interest rate variations and trends\n';
userPrompt += '- Concentration risks\n';
userPrompt += '- Any unusual patterns or outliers';

template.User_Prompt__c = userPrompt;

// Check if template already exists
List<AI_Prompt_Template__c> existing = [
    SELECT Id, Name
    FROM AI_Prompt_Template__c
    WHERE Template_Type__c = 'Risk Analysis'
    LIMIT 1
];

if (!existing.isEmpty()) {
    System.debug('=== TEMPLATE ALREADY EXISTS ===');
    System.debug('Existing Template ID: ' + existing[0].Id);
    System.debug('Existing Template Name: ' + existing[0].Name);
    System.debug('=== UPDATING EXISTING TEMPLATE ===');

    template.Id = existing[0].Id;
    update template;
    System.debug('Template updated successfully: ' + template.Id);
} else {
    System.debug('=== CREATING NEW TEMPLATE ===');
    insert template;
    System.debug('Template created successfully: ' + template.Id);
}

System.debug('=== TEMPLATE DETAILS ===');
System.debug('Name: ' + template.Name);
System.debug('Type: ' + template.Template_Type__c);
System.debug('Model: ' + template.Model__c);
System.debug('Active: ' + template.Active__c);
System.debug('Data Detail Level: ' + template.Data_Detail_Level__c);
