import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import analyzeProductPackage from '@salesforce/apex/LoanMomentumAIService.analyzeProductPackage';
import getQuickActionTemplates from '@salesforce/apex/LoanMomentumAIController.getQuickActionTemplates';
import getAnalysisHistory from '@salesforce/apex/LoanMomentumAIController.getAnalysisHistory';

export default class LoanMomentumAIAnalysis extends NavigationMixin(LightningElement) {
    @api recordId; // Product Package Id
    @api isOpen = false;

    @track isLoading = false;
    @track isAnalyzing = false;
    @track selectedTemplateId;
    @track selectedTemplateType; // Track template type for conditional rendering
    @track analysisResult;
    @track errorMessage;
    @track availableTemplates = [];
    @track showRawJson = false;
    @track parsedAnalysis = null;
    @track showHistory = false;
    @track analysisHistory = [];
    @track isChatOpen = false;

    // Quick action template IDs
    @track riskAnalysisTemplateId;
    @track metricsTemplateId;
    @track complianceTemplateId;
    @track reportTemplateId;

    // Analysis stages for progress
    @track currentStage = '';
    @track currentProgress = 0;
    @track stages = [
        { name: 'Gathering loan comparison data', icon: 'utility:database', completed: false, current: false },
        { name: 'Analyzing risk indicators', icon: 'utility:analytics', completed: false, current: false },
        { name: 'Calculating portfolio metrics', icon: 'utility:calculated_insights', completed: false, current: false },
        { name: 'Generating recommendations', icon: 'utility:knowledge_base', completed: false, current: false },
        { name: 'Finalizing analysis', icon: 'utility:check', completed: false, current: false }
    ];

    connectedCallback() {
        this.loadTemplates();
        this.loadAnalysisHistory();
    }

    // Load available templates
    async loadTemplates() {
        this.isLoading = true;
        try {
            const templateMap = await getQuickActionTemplates();

            // Map templates to IDs (only if they exist)
            this.riskAnalysisTemplateId = templateMap['Risk Analysis']?.Id || null;
            this.metricsTemplateId = templateMap['Metrics Dashboard']?.Id || null;
            this.complianceTemplateId = templateMap['Compliance Check']?.Id || null;
            this.reportTemplateId = templateMap['Executive Report']?.Id || null;

            // Build available templates array for UI (only configured ones)
            this.availableTemplates = Object.values(templateMap);

        } catch (error) {
            // Silently handle template loading errors
        } finally {
            this.isLoading = false;
        }
    }

    // Load analysis history
    async loadAnalysisHistory() {
        if (!this.recordId) return;

        try {
            const history = await getAnalysisHistory({
                productPackageId: this.recordId,
                limitCount: 10
            });

            this.analysisHistory = history.map(item => ({
                ...item,
                formattedDate: new Date(item.Analysis_Date__c).toLocaleDateString() + ' ' +
                              new Date(item.Analysis_Date__c).toLocaleTimeString(),
                templateName: item.Prompt_Template__r?.Name || 'Unknown',
                userName: item.User__r?.Name || 'Unknown',
                isSuccess: item.Status__c === 'Completed',
                formattedCost: item.Cost__c ? '$' + item.Cost__c.toFixed(4) : '$0.00'
            }));
        } catch (error) {
            // Silently handle history loading errors
        }
    }

    // Quick action handlers
    handleRiskAnalysis() {
        if (this.riskAnalysisTemplateId) {
            this.startAnalysis(this.riskAnalysisTemplateId);
        } else {
            this.showError('Template Not Found', 'Risk Analysis template is not configured');
        }
    }

    handleMetricsDashboard() {
        if (this.metricsTemplateId) {
            this.startAnalysis(this.metricsTemplateId);
        } else {
            this.showError('Template Not Found', 'Metrics Dashboard template is not configured');
        }
    }

    handleComplianceCheck() {
        if (this.complianceTemplateId) {
            this.startAnalysis(this.complianceTemplateId);
        } else {
            this.showError('Template Not Found', 'Compliance Check template is not configured');
        }
    }

    handleExecutiveReport() {
        if (this.reportTemplateId) {
            this.startAnalysis(this.reportTemplateId);
        } else {
            this.showError('Template Not Found', 'Executive Report template is not configured');
        }
    }

    // Open AI Chat
    handleOpenChat() {
        this.isChatOpen = true;
        // Close the analysis modal when opening chat
        this.isOpen = false;
    }

    // Print/Export PDF handler - Uses Visualforce Page for reliable PDF generation
    handlePrintReport() {
        if (!this.analysisResult || !this.analysisResult.content) {
            this.showError('Print Error', 'No analysis content to print');
            return;
        }

        const templateType = this.selectedTemplateType || 'Analysis Report';

        // Use analysisId if available (loads data from the record), otherwise pass data directly
        let vfPageUrl;
        if (this.analysisResult.analysisId) {
            // Use record ID - VF page will load data from the record
            vfPageUrl = `/apex/LoanMomentumAIAnalysisPrintPage?logId=${this.analysisResult.analysisId}&templateType=${encodeURIComponent(templateType)}`;
        } else {
            // Fallback: pass data directly (may have URL length issues for large data)
            const jsonData = encodeURIComponent(this.analysisResult.content);
            vfPageUrl = `/apex/LoanMomentumAIAnalysisPrintPage?templateType=${encodeURIComponent(templateType)}&data=${jsonData}`;
        }

        // Close modal first, then open the VF page in a new tab
        // This avoids issues with window.open being blocked inside modal context
        this.isOpen = false;

        // Use setTimeout to ensure modal is closed before opening new tab
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(() => {
            window.open(vfPageUrl, '_blank');
        }, 100);
    }

    // Getter for raw JSON button label
    get rawJsonButtonLabel() {
        return this.showRawJson ? 'Hide JSON' : 'View JSON';
    }

    // Progress animation interval reference
    progressInterval = null;

    // Start AI analysis
    async startAnalysis(templateId) {
        if (!this.recordId) {
            this.showError('Error', 'No Product Package ID provided');
            return;
        }

        // Capture template type for conditional rendering
        const template = this.availableTemplates.find(t => t.Id === templateId);
        this.selectedTemplateType = template?.Template_Type__c || 'Risk Analysis';

        this.isAnalyzing = true;
        this.analysisResult = null;
        this.errorMessage = null;
        this.resetStages();
        this.currentProgress = 0;

        // Start continuous progress animation
        this.startProgressAnimation();

        try {
            // Call AI service (progress animates continuously in background)
            const result = await analyzeProductPackage({
                productPackageId: this.recordId,
                templateId: templateId
            });

            // Stop animation and jump to 100%
            this.stopProgressAnimation();
            this.currentProgress = 100;
            this.updateStage(4); // Final stage

            await this.sleep(300);

            if (result.success) {
                this.analysisResult = result;
                this.parseAnalysisResult(result.content);
                this.showSuccess('Analysis Complete', 'AI analysis completed successfully');
                // Reload history to show the new analysis
                this.loadAnalysisHistory();
            } else {
                this.errorMessage = result.errorMessage || 'Analysis failed';
                this.showError('Analysis Failed', this.errorMessage);
            }

        } catch (error) {
            this.stopProgressAnimation();
            const msgs = this._reduceErrors(error);
            const errorMsg = msgs.join('; ') || 'An unknown error occurred';
            this.errorMessage = errorMsg;
            this.showError('Analysis Error', errorMsg);
        } finally {
            this.isAnalyzing = false;
        }
    }

    // Start continuous smooth progress animation
    startProgressAnimation() {
        let progress = 0;
        let stageIndex = 0;
        const maxProgress = 90; // Cap at 90% until complete

        this.progressInterval = setInterval(() => {
            // Smooth increment - faster at start, slower towards end
            const increment = Math.max(0.3, (maxProgress - progress) / 80);
            progress = Math.min(maxProgress, progress + increment);
            this.currentProgress = Math.round(progress);

            // Update stages based on progress
            const newStageIndex = Math.floor((progress / 100) * this.stages.length);
            if (newStageIndex !== stageIndex && newStageIndex < this.stages.length) {
                stageIndex = newStageIndex;
                this.updateStage(stageIndex);
            }
        }, 50); // Update every 50ms for smooth animation
    }

    // Stop progress animation
    stopProgressAnimation() {
        if (this.progressInterval) {
            clearInterval(this.progressInterval);
            this.progressInterval = null;
        }
    }

    // Stage management
    resetStages() {
        this.stages = this.stages.map(stage => ({
            ...stage,
            completed: false,
            current: false
        }));
        this.currentStage = this.stages[0]?.name || '';
    }

    updateStage(stageIndex) {
        this.stages = this.stages.map((stage, index) => {
            if (index < stageIndex) {
                return { ...stage, completed: true, current: false };
            } else if (index === stageIndex) {
                return { ...stage, completed: false, current: true };
            } else {
                return { ...stage, completed: false, current: false };
            }
        });
        if (this.stages[stageIndex]) {
            this.currentStage = this.stages[stageIndex].name;
        }
    }

    // Utility: sleep for delay
    sleep(ms) {
        return new Promise(resolve => setTimeout(resolve, ms));
    }

    // Cleanup on disconnect
    disconnectedCallback() {
        this.stopProgressAnimation();
    }

    // Modal handlers
    @api
    openModal() {
        this.isOpen = true;
        this.analysisResult = null;
        this.errorMessage = null;
        this.resetStages();
    }

    @api
    closeModal() {
        this.isOpen = false;
        this.analysisResult = null;
        this.errorMessage = null;
        this.isAnalyzing = false;
    }

    handleClose() {
        this.closeModal();
    }

    // History handlers
    toggleHistory() {
        this.showHistory = !this.showHistory;
        if (this.showHistory) {
            this.analysisResult = null;
            this.errorMessage = null;
        }
    }

    handleViewHistory(event) {
        const historyId = event.currentTarget.dataset.id;
        const historyItem = this.analysisHistory.find(item => item.Id === historyId);

        if (historyItem && historyItem.Result_JSON__c) {
            this.analysisResult = {
                success: true,
                content: historyItem.Result_JSON__c,
                tokensUsed: historyItem.Tokens_Used__c || 0,
                cost: historyItem.Cost__c || 0,
                analysisId: historyItem.Id
            };
            this.selectedTemplateType = historyItem.Prompt_Template__r?.Template_Type__c || 'Risk Analysis';
            this.parseAnalysisResult(historyItem.Result_JSON__c);
            this.showHistory = false;
        }
    }

    handleNavigateToLoan(event) {
        const loanId = event.currentTarget.dataset.loanid;
        if (loanId) {
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: loanId,
                    actionName: 'view'
                }
            });
        }
    }

    // Getters
    get isReady() {
        return !this.isLoading;
    }

    get notAnalyzing() {
        return !this.isAnalyzing;
    }

    get notShowingHistory() {
        return !this.showHistory;
    }

    get noAnalysisResult() {
        return !this.hasAnalysisResult;
    }

    get hasTemplates() {
        return this.availableTemplates && this.availableTemplates.length > 0;
    }

    get hasAnyConfiguredTemplate() {
        return this.riskAnalysisTemplateId || this.metricsTemplateId ||
               this.complianceTemplateId || this.reportTemplateId;
    }

    get showRiskAnalysis() {
        return this.riskAnalysisTemplateId != null;
    }

    get showMetrics() {
        return this.metricsTemplateId != null;
    }

    get showCompliance() {
        return this.complianceTemplateId != null;
    }

    get showReport() {
        return this.reportTemplateId != null;
    }

    get hasAnalysisResult() {
        return this.analysisResult && this.analysisResult.success;
    }

    get hasError() {
        return this.errorMessage != null;
    }

    get hasHistory() {
        return this.analysisHistory && this.analysisHistory.length > 0;
    }

    get historyButtonLabel() {
        return this.showHistory ? 'Back to Analysis' : 'View History';
    }

    get historyButtonIcon() {
        return this.showHistory ? 'utility:back' : 'utility:clock';
    }

    get progressBarStyle() {
        return `width: ${this.currentProgress}%`;
    }

    get progressRingStyle() {
        // SVG circle with r=70 has circumference = 2 * PI * r = 439.82
        const circumference = 439.82;
        const offset = circumference - (this.currentProgress / 100) * circumference;
        return `stroke-dasharray: ${circumference}; stroke-dashoffset: ${offset}`;
    }

    // Parse analysis JSON and extract structured data
    parseAnalysisResult(content) {
        try {
            this.parsedAnalysis = JSON.parse(content);

            // Enrich key findings with affected_loans_count and clickable loan IDs
            if (this.parsedAnalysis.key_findings) {
                this.parsedAnalysis.key_findings = this.parsedAnalysis.key_findings.map(finding => {
                    let affectedLoans = finding.affected_loans || [];

                    // Normalize affected_loans to always be objects with id and name
                    // Handle both old format (strings) and new format (objects)
                    const normalizedLoans = affectedLoans.map(loan => {
                        if (typeof loan === 'string') {
                            // Old format: just a string (ID or name)
                            return { id: loan, name: loan };
                        } else if (loan && typeof loan === 'object') {
                            // New format: object with id and name
                            return {
                                id: loan.id || loan.name || 'Unknown',
                                name: loan.name || loan.id || 'Unknown Loan'
                            };
                        }
                        return { id: 'Unknown', name: 'Unknown Loan' };
                    });

                    return {
                        ...finding,
                        affected_loans_count: affectedLoans.length,
                        affected_loans_display: normalizedLoans.slice(0, 5)
                    };
                });
            }
        } catch (e) {
            this.parsedAnalysis = null;
        }
    }

    // Toggle raw JSON view
    toggleRawJson() {
        this.showRawJson = !this.showRawJson;
    }

    // Template type getters for conditional rendering
    get isRiskAnalysis() {
        return this.selectedTemplateType === 'Risk Analysis';
    }

    get isMetricsDashboard() {
        return this.selectedTemplateType === 'Metrics Dashboard';
    }

    get isComplianceCheck() {
        return this.selectedTemplateType === 'Compliance Check';
    }

    get isExecutiveReport() {
        return this.selectedTemplateType === 'Executive Report';
    }

    // Dashboard getters
    get overallRiskScore() {
        return this.parsedAnalysis?.overall_risk_score || 'N/A';
    }

    get riskLevel() {
        return this.overallRiskScore.toLowerCase();
    }

    get summary() {
        return this.parsedAnalysis?.summary || '';
    }

    get redFlags() {
        return this.parsedAnalysis?.red_flags || [];
    }

    get hasRedFlags() {
        return this.redFlags.length > 0;
    }

    get creditRisk() {
        return this.parsedAnalysis?.risk_categories?.credit_risk;
    }

    get concentrationRisk() {
        return this.parsedAnalysis?.risk_categories?.concentration_risk;
    }

    get marketRisk() {
        return this.parsedAnalysis?.risk_categories?.market_risk;
    }

    get operationalRisk() {
        return this.parsedAnalysis?.risk_categories?.operational_risk;
    }

    get keyFindings() {
        return this.parsedAnalysis?.key_findings || [];
    }

    get hasKeyFindings() {
        return this.keyFindings.length > 0;
    }

    get recommendations() {
        const recs = this.parsedAnalysis?.recommendations || [];
        // Enrich recommendations with isLast flag for timeline visualization
        return recs.map((rec, index) => ({
            ...rec,
            isLast: index === recs.length - 1,
            notIsLast: index !== recs.length - 1
        }));
    }

    get hasRecommendations() {
        return this.recommendations.length > 0;
    }

    get totalLoansAnalyzed() {
        return this.parsedAnalysis?.portfolio_metrics?.total_loans_analyzed || 0;
    }

    get highRiskLoans() {
        return this.parsedAnalysis?.portfolio_metrics?.high_risk_loans || 0;
    }

    // Visual chart data getters
    get riskDistributionData() {
        if (!this.parsedAnalysis?.risk_categories) return null;

        const risks = this.parsedAnalysis.risk_categories;
        const data = {
            low: 0,
            medium: 0,
            high: 0,
            critical: 0
        };

        // Count risk levels across all categories
        Object.values(risks).forEach(risk => {
            const score = risk.score?.toLowerCase();
            if (score === 'low') data.low++;
            else if (score === 'medium') data.medium++;
            else if (score === 'high') data.high++;
            else if (score === 'critical') data.critical++;
        });

        const total = data.low + data.medium + data.high + data.critical;
        if (total === 0) return null;

        const lowPct = (data.low / total) * 100;
        const mediumPct = (data.medium / total) * 100;
        const highPct = (data.high / total) * 100;
        const criticalPct = (data.critical / total) * 100;

        return {
            low: {
                count: data.low,
                percentage: Math.round(lowPct),
                barStyle: `width: ${lowPct}%`
            },
            medium: {
                count: data.medium,
                percentage: Math.round(mediumPct),
                barStyle: `width: ${mediumPct}%`
            },
            high: {
                count: data.high,
                percentage: Math.round(highPct),
                barStyle: `width: ${highPct}%`
            },
            critical: {
                count: data.critical,
                percentage: Math.round(criticalPct),
                barStyle: `width: ${criticalPct}%`
            }
        };
    }

    get hasRiskDistribution() {
        return this.riskDistributionData !== null;
    }

    get portfolioHealthPercentage() {
        if (!this.totalLoansAnalyzed || this.totalLoansAnalyzed === 0) return 0;
        const healthyLoans = this.totalLoansAnalyzed - this.highRiskLoans;
        return Math.round((healthyLoans / this.totalLoansAnalyzed) * 100);
    }

    get portfolioHealthStyle() {
        return `width: ${this.portfolioHealthPercentage}%`;
    }

    // Executive Report getters
    get executiveSummaryText() {
        return this.parsedAnalysis?.portfolio_overview || this.parsedAnalysis?.summary || '';
    }

    get keyHighlights() {
        const highlights = this.parsedAnalysis?.key_highlights || this.parsedAnalysis?.key_findings || [];
        // Normalize to array of strings - handles both string arrays and object arrays
        return this.normalizeToStringArray(highlights, 'highlight');
    }

    get materialRisks() {
        const risks = this.parsedAnalysis?.material_risks || this.parsedAnalysis?.red_flags || [];
        // Normalize to array of strings
        return this.normalizeToStringArray(risks, 'risk');
    }

    get strategicRecommendations() {
        return this.parsedAnalysis?.strategic_recommendations || this.parsedAnalysis?.recommendations || [];
    }

    get nextSteps() {
        return this.parsedAnalysis?.next_steps || [];
    }

    // Compliance Check getters - handle multiple possible field names from AI
    get complianceStatus() {
        return this.parsedAnalysis?.compliance_status ||
               this.parsedAnalysis?.regulatoryComplianceStatus?.overall ||
               this.parsedAnalysis?.status ||
               'Unknown';
    }

    get policyIssues() {
        const issues = this.parsedAnalysis?.policy_issues ||
                       this.parsedAnalysis?.policyAdherenceIssues ||
                       this.parsedAnalysis?.policy_adherence_issues || [];
        // Normalize to array of strings if it's array of objects
        return this.normalizeToStringArray(issues, 'issue');
    }

    get documentationGaps() {
        const gaps = this.parsedAnalysis?.documentation_gaps ||
                     this.parsedAnalysis?.documentationGaps || [];
        // Normalize to array of strings if it's array of objects
        return this.normalizeToStringArray(gaps, 'missingDocuments');
    }

    get complianceConcerns() {
        const concerns = this.parsedAnalysis?.compliance_concerns ||
                         this.parsedAnalysis?.highPriorityComplianceConcerns ||
                         this.parsedAnalysis?.high_priority_compliance_concerns ||
                         this.parsedAnalysis?.red_flags || [];
        // Normalize to array of strings if it's array of objects
        return this.normalizeToStringArray(concerns, 'concern');
    }

    get remediationRecommendations() {
        const recs = this.parsedAnalysis?.remediation_recommendations ||
                     this.parsedAnalysis?.remediationRecommendations ||
                     this.parsedAnalysis?.recommendations || [];
        // Ensure array of objects with recommendation field
        return recs.map(rec => {
            if (typeof rec === 'string') {
                return { recommendation: rec, priority: 'Medium' };
            }
            return {
                recommendation: rec.recommendation || rec.recommendedAction || rec.action || JSON.stringify(rec),
                priority: rec.priority || 'Medium'
            };
        });
    }

    // Helper to normalize arrays that might contain objects or strings
    normalizeToStringArray(arr, primaryField) {
        if (!Array.isArray(arr)) return [];
        return arr.map(item => {
            if (typeof item === 'string') return item;
            if (typeof item === 'object') {
                // Try common field names
                return item[primaryField] || item.description || item.issue || item.concern || item.gap || JSON.stringify(item);
            }
            return String(item);
        });
    }

    // Metrics Dashboard getters
    get portfolioSummary() {
        return this.parsedAnalysis?.portfolio_summary || this.parsedAnalysis?.summary || '';
    }

    get performanceMetrics() {
        return this.parsedAnalysis?.performance_metrics || this.parsedAnalysis?.portfolio_metrics || {};
    }

    get trendAnalysis() {
        return this.parsedAnalysis?.trend_analysis || [];
    }

    get trendObservations() {
        const trends = this.parsedAnalysis?.trend_observations || this.parsedAnalysis?.trend_analysis || [];
        return this.normalizeToStringArray(trends, 'observation');
    }

    get notableFindings() {
        return this.parsedAnalysis?.notable_findings || this.parsedAnalysis?.key_findings || [];
    }

    get improvementOpportunities() {
        const opportunities = this.parsedAnalysis?.improvement_opportunities || [];
        return this.normalizeToStringArray(opportunities, 'opportunity');
    }

    get loanComparisonTable() {
        return this.parsedAnalysis?.loan_comparison_table || [];
    }

    get hasLoanComparisonTable() {
        return this.loanComparisonTable && this.loanComparisonTable.length > 0;
    }

    get hasTrendObservations() {
        return this.trendObservations && this.trendObservations.length > 0;
    }

    get hasImprovementOpportunities() {
        return this.improvementOpportunities && this.improvementOpportunities.length > 0;
    }

    get analysisContent() {
        if (!this.analysisResult) return '';

        // Try to parse JSON for better display
        try {
            const parsed = JSON.parse(this.analysisResult.content);
            return JSON.stringify(parsed, null, 2);
        } catch (e) {
            // Return as-is if not JSON
            return this.analysisResult.content;
        }
    }

    get tokensUsed() {
        return this.analysisResult ? this.analysisResult.tokensUsed : 0;
    }

    get cost() {
        if (this.analysisResult && this.analysisResult.cost != null) {
            return '$' + this.analysisResult.cost.toFixed(4);
        }
        return '$0.00';
    }

    get modalClass() {
        return this.isOpen ? 'slds-modal slds-fade-in-open' : 'slds-modal';
    }

    get backdropClass() {
        return this.isOpen ? 'slds-backdrop slds-backdrop_open' : 'slds-backdrop';
    }

    /**
     * Normalises the various Apex / LDS error shapes into a flat string array.
     */
    _reduceErrors(error) {
        if (!error) {
            return ['Unknown error'];
        }
        if (typeof error === 'string') {
            return [error];
        }
        if (Array.isArray(error)) {
            return error.reduce((acc, e) => acc.concat(this._reduceErrors(e)), []);
        }
        if (typeof error.message === 'string') {
            return [error.message];
        }
        if (error.body) {
            if (typeof error.body.message === 'string') {
                return [error.body.message];
            }
            if (Array.isArray(error.body)) {
                return error.body.reduce(
                    (acc, e) => acc.concat(this._reduceErrors(e)),
                    []
                );
            }
            if (typeof error.body === 'string') {
                return [error.body];
            }
        }
        if (typeof error.statusText === 'string') {
            return [error.statusText];
        }
        return [JSON.stringify(error)];
    }

    // Error handling
    getErrorMessage(error) {
        if (error.body) {
            if (error.body.message) {
                return error.body.message;
            }
            if (error.body.pageErrors && error.body.pageErrors.length > 0) {
                return error.body.pageErrors[0].message;
            }
        }
        return error.message || 'An unknown error occurred';
    }

    showSuccess(title, message) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant: 'success',
            mode: 'dismissable'
        }));
    }

    showError(title, message) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant: 'error',
            mode: 'sticky'
        }));
    }
}
