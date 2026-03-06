/**
 * Anonymous Apex script to update the Risk Analysis template
 * with proper JSON structure including product_package_highlights
 *
 * Run in: Developer Console > Debug > Open Execute Anonymous Window
 */

// Find the Risk Analysis template
List<AI_Prompt_Template__c> templates = [
    SELECT Id, Name, Template_Type__c, User_Prompt__c, System_Prompt__c
    FROM AI_Prompt_Template__c
    WHERE Template_Type__c = 'Risk Analysis'
    LIMIT 1
];

if (templates.isEmpty()) {
    System.debug('No Risk Analysis template found. Creating one...');

    AI_Prompt_Template__c newTemplate = new AI_Prompt_Template__c(
        Name = 'Risk Analysis - Credit Officer View',
        Template_Type__c = 'Risk Analysis',
        Category__c = 'Analysis',
        Model__c = 'gpt-4-turbo',
        Max_Tokens__c = 4000,
        Temperature__c = 0.3,
        Response_Format__c = 'JSON',
        Data_Detail_Level__c = 'FULL',
        Is_Active__c = true
    );

    templates.add(newTemplate);
}

AI_Prompt_Template__c template = templates[0];

// Update the System Prompt
template.System_Prompt__c = 'You are an expert commercial loan risk analyst with 20+ years of experience in credit risk assessment, portfolio management, and regulatory compliance. You provide detailed, actionable risk analysis focused on helping credit officers make informed decisions. Always structure your response as valid JSON.';

// Update the User Prompt with comprehensive JSON structure
template.User_Prompt__c = 'Analyze this loan portfolio data and provide a comprehensive risk assessment.\n\n' +
    'PORTFOLIO DATA:\n{{PRODUCT_PACKAGE_DATA}}\n\n' +
    'Provide your analysis as a JSON object with this EXACT structure:\n' +
    '{\n' +
    '  "overall_risk_score": "LOW|MEDIUM|HIGH|CRITICAL",\n' +
    '  "risk_score_rationale": "Brief explanation of the overall risk score",\n' +
    '  "summary": "Executive summary (2-3 sentences)",\n' +
    '  "red_flags": ["Critical issue 1", "Critical issue 2"],\n' +
    '  "key_findings": [\n' +
    '    {"finding": "Description", "severity": "High|Medium|Low", "impact": "Business impact", "affected_loans": ["Loan Name 1"]}\n' +
    '  ],\n' +
    '  "risk_categories": {\n' +
    '    "credit_risk": {"score": "LOW|MEDIUM|HIGH", "description": "Assessment", "factors": ["Factor 1"]},\n' +
    '    "concentration_risk": {"score": "LOW|MEDIUM|HIGH", "description": "Assessment", "factors": ["Factor 1"]},\n' +
    '    "market_risk": {"score": "LOW|MEDIUM|HIGH", "description": "Assessment", "factors": ["Factor 1"]},\n' +
    '    "operational_risk": {"score": "LOW|MEDIUM|HIGH", "description": "Assessment", "factors": ["Factor 1"]}\n' +
    '  },\n' +
    '  "product_package_highlights": {\n' +
    '    "key_deal_terms": ["Important term 1", "Important term 2"],\n' +
    '    "material_pp_changes": [\n' +
    '      {"section": "Section Name", "field": "Field Name", "from": "Old Value", "to": "New Value", "impact": "Impact description"}\n' +
    '    ],\n' +
    '    "related_data_observations": ["Observation about related records 1"]\n' +
    '  },\n' +
    '  "loan_level_analysis": [\n' +
    '    {\n' +
    '      "loan_name": "Loan Name",\n' +
    '      "risk_score": "LOW|MEDIUM|HIGH",\n' +
    '      "key_changes": [\n' +
    '        {"field": "Field", "from": "Old", "to": "New", "impact": "Impact"}\n' +
    '      ],\n' +
    '      "concerns": ["Concern 1"],\n' +
    '      "positives": ["Positive 1"]\n' +
    '    }\n' +
    '  ],\n' +
    '  "significant_changes": [\n' +
    '    {"loan_name": "Name", "field": "Field", "from_value": "Old", "to_value": "New", "change_pct": "+15%", "risk_impact": "Description"}\n' +
    '  ],\n' +
    '  "watchlist_recommendations": [\n' +
    '    {"loan_name": "Name", "reason": "Why to watch", "monitoring_frequency": "Monthly"}\n' +
    '  ],\n' +
    '  "recommendations": [\n' +
    '    {"recommendation": "Action to take", "priority": "High|Medium|Low", "rationale": "Why"}\n' +
    '  ],\n' +
    '  "action_items_by_owner": {\n' +
    '    "relationship_manager": ["Action 1"],\n' +
    '    "credit_analyst": ["Action 1"],\n' +
    '    "risk_committee": ["Action 1"]\n' +
    '  },\n' +
    '  "portfolio_metrics": {\n' +
    '    "total_loans_analyzed": 0,\n' +
    '    "high_risk_loans": 0,\n' +
    '    "total_exposure": "$0",\n' +
    '    "average_risk_grade": "Grade"\n' +
    '  }\n' +
    '}\n\n' +
    'IMPORTANT:\n' +
    '- Analyze the Product Package data thoroughly and include key_deal_terms and related_data_observations\n' +
    '- Compare proposed vs existing loan values and highlight material changes\n' +
    '- Identify loans that should be on the watchlist with clear reasons\n' +
    '- Provide actionable recommendations with clear ownership\n' +
    '- Return ONLY valid JSON, no additional text';

upsert template;
System.debug('Template updated successfully: ' + template.Id);
