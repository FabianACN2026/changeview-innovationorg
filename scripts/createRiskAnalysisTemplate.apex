// Create Risk Analysis template that matches Loan Momentum cache structure

AI_Prompt_Template__c template = new AI_Prompt_Template__c();
template.Name = 'Risk Analysis';
template.Template_Type__c = 'Risk Analysis';
template.Category__c = 'Analysis';
template.Active__c = true;
template.Model__c = 'gpt-4-turbo';
template.Max_Tokens__c = 2000;
template.Temperature__c = 0.3;
template.Response_Format__c = 'JSON';
template.Data_Detail_Level__c = 'FULL';
template.Expected_Cost_Per_Call__c = 0.08;

// System Prompt - defines the AI's role
template.System_Prompt__c = 'You are an expert commercial loan risk analyst with 20+ years of experience in portfolio risk assessment. You specialize in analyzing loan comparison data to identify credit risks, concentration risks, and compliance issues. Your analysis must be data-driven, actionable, and formatted as valid JSON.';

// User Prompt - the actual request with data placeholder
String userPrompt = '';
userPrompt += 'TASK: Analyze the following loan comparison data from our Loan Momentum system and provide a comprehensive risk assessment.\n\n';
userPrompt += 'LOAN COMPARISON DATA:\n';
userPrompt += '{{PRODUCT_PACKAGE_DATA}}\n\n';
userPrompt += 'CONTEXT:\n';
userPrompt += '- Each loan pair shows "Proposed" (new loan) vs "Existing" (current portfolio loan)\n';
userPrompt += '- Fields include financial metrics, borrower info, collateral details, and risk indicators\n';
userPrompt += '- Level1Sections, Level2Sections, and Level3Sections contain grouped field comparisons\n';
userPrompt += '- Look for hasDifferences=true to identify changes between proposed and existing loans\n\n';
userPrompt += 'ANALYSIS REQUIREMENTS:\n';
userPrompt += '1. Assess overall portfolio risk level (LOW, MEDIUM, HIGH, CRITICAL)\n';
userPrompt += '2. Identify top 5 key risk findings with specific loan references\n';
userPrompt += '3. Categorize risks by type: Credit Risk, Market Risk, Operational Risk, Concentration Risk\n';
userPrompt += '4. Provide actionable recommendations with priority levels\n';
userPrompt += '5. Calculate portfolio-level metrics where data is available\n\n';
userPrompt += 'OUTPUT FORMAT (Valid JSON):\n';
userPrompt += '{\n';
userPrompt += '  "overall_risk_score": "LOW|MEDIUM|HIGH|CRITICAL",\n';
userPrompt += '  "summary": "2-3 sentence executive summary of risk assessment",\n';
userPrompt += '  "key_findings": [\n';
userPrompt += '    {\n';
userPrompt += '      "finding": "Description of the finding",\n';
userPrompt += '      "severity": "LOW|MEDIUM|HIGH|CRITICAL",\n';
userPrompt += '      "affected_loans": ["Loan ID or Name"],\n';
userPrompt += '      "impact": "Potential impact description"\n';
userPrompt += '    }\n';
userPrompt += '  ],\n';
userPrompt += '  "risk_categories": {\n';
userPrompt += '    "credit_risk": {\n';
userPrompt += '      "score": "LOW|MEDIUM|HIGH|CRITICAL",\n';
userPrompt += '      "issues": ["Issue 1", "Issue 2"],\n';
userPrompt += '      "affected_loan_count": 0\n';
userPrompt += '    },\n';
userPrompt += '    "concentration_risk": {\n';
userPrompt += '      "score": "LOW|MEDIUM|HIGH|CRITICAL",\n';
userPrompt += '      "issues": ["Issue 1"],\n';
userPrompt += '      "affected_loan_count": 0\n';
userPrompt += '    },\n';
userPrompt += '    "market_risk": {\n';
userPrompt += '      "score": "LOW|MEDIUM|HIGH|CRITICAL",\n';
userPrompt += '      "issues": ["Issue 1"],\n';
userPrompt += '      "affected_loan_count": 0\n';
userPrompt += '    },\n';
userPrompt += '    "operational_risk": {\n';
userPrompt += '      "score": "LOW|MEDIUM|HIGH|CRITICAL",\n';
userPrompt += '      "issues": ["Issue 1"],\n';
userPrompt += '      "affected_loan_count": 0\n';
userPrompt += '    }\n';
userPrompt += '  },\n';
userPrompt += '  "recommendations": [\n';
userPrompt += '    {\n';
userPrompt += '      "priority": "HIGH|MEDIUM|LOW",\n';
userPrompt += '      "recommendation": "Specific action to take",\n';
userPrompt += '      "rationale": "Why this is important",\n';
userPrompt += '      "timeline": "Immediate|Short-term|Long-term"\n';
userPrompt += '    }\n';
userPrompt += '  ],\n';
userPrompt += '  "portfolio_metrics": {\n';
userPrompt += '    "total_loans_analyzed": 0,\n';
userPrompt += '    "high_risk_loans": 0,\n';
userPrompt += '    "loans_with_significant_changes": 0,\n';
userPrompt += '    "compliance_flags": 0\n';
userPrompt += '  },\n';
userPrompt += '  "red_flags": [\n';
userPrompt += '    "Critical issues requiring immediate attention"\n';
userPrompt += '  ]\n';
userPrompt += '}\n\n';
userPrompt += 'ANALYSIS FOCUS AREAS:\n';
userPrompt += '- LTV (Loan-to-Value) ratios > 80%\n';
userPrompt += '- DSCR (Debt Service Coverage Ratio) < 1.25\n';
userPrompt += '- Interest rate spreads and trends\n';
userPrompt += '- Borrower concentration (same borrower, industry, geography)\n';
userPrompt += '- Collateral quality and diversification\n';
userPrompt += '- Covenant compliance\n';
userPrompt += '- Maturity concentration\n';
userPrompt += '- Significant differences between proposed and existing loans\n';
userPrompt += '- Missing or incomplete data points\n\n';
userPrompt += 'Note: Base your analysis ONLY on the data provided. If certain metrics are not available, note this in your findings.';

template.User_Prompt__c = userPrompt;

// Check if template exists and upsert
List<AI_Prompt_Template__c> existing = [
    SELECT Id FROM AI_Prompt_Template__c
    WHERE Template_Type__c = 'Risk Analysis'
    LIMIT 1
];

if (!existing.isEmpty()) {
    template.Id = existing[0].Id;
    System.debug('=== UPDATING EXISTING RISK ANALYSIS TEMPLATE ===');
} else {
    System.debug('=== CREATING NEW RISK ANALYSIS TEMPLATE ===');
}

upsert template;

System.debug('Risk Analysis Template ID: ' + template.Id);
System.debug('Template Name: ' + template.Name);
System.debug('Model: ' + template.Model__c);
System.debug('Data Detail Level: ' + template.Data_Detail_Level__c);
System.debug('Max Tokens: ' + template.Max_Tokens__c);
System.debug('Temperature: ' + template.Temperature__c);
System.debug('Response Format: ' + template.Response_Format__c);
System.debug('=== TEMPLATE CREATED/UPDATED SUCCESSFULLY ===');
