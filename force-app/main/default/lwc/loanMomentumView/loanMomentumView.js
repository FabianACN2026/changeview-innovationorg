import { LightningElement, api, wire, track } from 'lwc';
import getLoanMomentumData from '@salesforce/apex/LoanMomentumRuntimeController.getLoanMomentumData';
import getConfig from '@salesforce/apex/LoanMomentumConfigController.getConfig';
import refreshLoanMomentum from '@salesforce/apex/LoanMomentumPrecomputeInvoker.refreshLoanMomentum';
import getCacheStatus from '@salesforce/apex/LoanMomentumCacheService.getCacheStatus';
import { refreshApex } from '@salesforce/apex';

export default class LoanMomentumView extends LightningElement {
    @api recordId; // Product Package Id

    @track pairs = [];
    @track error;

    // Product Package data (displayed once at top)
    @track productPackage = null;

    // keep pristine Apex response
    rawPairs = [];
    rawProductPackage = null;

    // false = "Show Changes Only" (default)
    // true  = "Show All Fields"
    showAllFields = false;

    // ---------------------------------
    // Refresh / cache status state
    // ---------------------------------
    @track isRefreshing = false;
    @track lastRefreshStatus;
    @track lastErrorMessage;
    @track lastBuiltOn; // from CacheStatusDto.lastBuiltOn

    wiredDataResult;
    wiredStatusResult;
    wiredConfigResult;

    // polling handle for status
    statusPollHandle;

    // ---------------------------------
    // Config / field override state
    // ---------------------------------
    configOverridesReady = false;
    overrides = {
        productPackage: {},
        loan: {},
        level1ByLabel: {},
        level2JunctionByLabel: {},
        level2TargetByLabel: {},
        level3ParentByLabel: {},
        level3NestedByLabel: {},
        productPackageSectionsById: {},
        loanSectionsById: {}
    };

    // ---------------------------------
    // AI Analysis state
    // ---------------------------------
    @track isAIModalOpen = false;

    // -----------------------------
    // Lifecycle
    // -----------------------------
    disconnectedCallback() {
        this.clearStatusPolling();
    }

    // -----------------------------
    // UI getters
    // -----------------------------
    get toggleLabel() {
        return this.showAllFields ? 'Show Changes Only' : 'Show All Fields';
    }

    // Unified busy state: used for button + loading bar
    get isBusy() {
        return this.isRefreshing || this.lastRefreshStatus === 'BUILDING';
    }

    get refreshButtonLabel() {
        return this.isBusy ? 'Updating…' : 'Update Loan Sync';
    }

    get hasPairs() {
        return this.pairs && this.pairs.length > 0;
    }

    get hasProductPackage() {
        return this.productPackage && 
               this.productPackage.isVisible !== false &&
               this.productPackage.fields && 
               this.productPackage.fields.length > 0;
    }

    get errorMessage() {
        if (!this.error) {
            return '';
        }
        const msgs = this._reduceErrors(this.error);
        return msgs.join('; ');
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

    // Last sync display under subtitle
    get hasLastSync() {
        return !!this.lastBuiltOn;
    }

    get lastSyncDisplay() {
        if (!this.lastBuiltOn) {
            return '';
        }

        try {
            const dt = new Date(this.lastBuiltOn);
            const now = new Date();
            const diffMs = now.getTime() - dt.getTime();
            const oneMinute = 60 * 1000;

            if (diffMs < oneMinute && diffMs >= 0) {
                return 'Just now';
            }

            const isSameDay =
                dt.getFullYear() === now.getFullYear() &&
                dt.getMonth() === now.getMonth() &&
                dt.getDate() === now.getDate();

            const timeFormatter = new Intl.DateTimeFormat(undefined, {
                hour: '2-digit',
                minute: '2-digit'
            });

            if (isSameDay) {
                return `Today, ${timeFormatter.format(dt)}`;
            }

            const dateTimeFormatter = new Intl.DateTimeFormat(undefined, {
                year: 'numeric',
                month: 'short',
                day: '2-digit',
                hour: '2-digit',
                minute: '2-digit'
            });

            return dateTimeFormatter.format(dt);
        } catch (e) {
            return '';
        }
    }

    // -----------------------------
    // Wire: fetch loan momentum data (Product Package + Loan Pairs)
    // -----------------------------
    @wire(getLoanMomentumData, { productPackageId: '$recordId' })
    wiredData(value) {
        this.wiredDataResult = value;
        const { data, error } = value;

        if (data) {
            this.error = undefined;
            
            // Product Package
            this.rawProductPackage = data.productPackage;
            this.productPackage = this.normalizeProductPackage(this.rawProductPackage);
            
            // Loan Pairs
            this.rawPairs = data.loanPairs || [];
            this.pairs = this.normalizePairs(this.rawPairs);
        } else if (error) {
            this.error = error;
            this.rawProductPackage = null;
            this.productPackage = null;
            this.rawPairs = [];
            this.pairs = [];
        }
    }

    // -----------------------------
    // Wire: fetch cache status
    // -----------------------------
    @wire(getCacheStatus, { productPackageId: '$recordId' })
    wiredStatus(value) {
        this.wiredStatusResult = value;
        const { data } = value || {};

        if (data) {
            this.lastRefreshStatus = data.status;
            this.lastErrorMessage = data.errorMessage;
            this.lastBuiltOn = data.lastBuiltOn;

            // If status is BUILDING when the component loads, start polling
            if (this.lastRefreshStatus === 'BUILDING') {
                this.startStatusPolling();
            }
        }
    }

    // -----------------------------
    // Wire: fetch config for overrides
    // -----------------------------
    @wire(getConfig)
    wiredConfig(value) {
        this.wiredConfigResult = value;
        const { data, error } = value;
        if (data) {
            try {
                const cfgWrapper = data;
                const cfg = JSON.parse(cfgWrapper.configJson || '{}');

                const overrides = {
                    productPackage: {},
                    loan: {},
                    level1ByLabel: {},
                    level2JunctionByLabel: {},
                    level2TargetByLabel: {},
                    level3ParentByLabel: {},
                    level3NestedByLabel: {}
                };

                if (cfg.productPackage && cfg.productPackage.fieldOverrides) {
                    overrides.productPackage = cfg.productPackage.fieldOverrides;
                }

                if (cfg.loan && cfg.loan.fieldOverrides) {
                    overrides.loan = cfg.loan.fieldOverrides;
                }

                if (Array.isArray(cfg.level1)) {
                    cfg.level1.forEach((row) => {
                        const label = row && row.label ? row.label : '';
                        if (!label) return;
                        overrides.level1ByLabel[label] = row.fieldOverrides || {};
                    });
                }

                if (Array.isArray(cfg.level2)) {
                    cfg.level2.forEach((row) => {
                        const label = row && row.label ? row.label : '';
                        if (!label) return;
                        overrides.level2JunctionByLabel[label] = row.junctionFieldOverrides || {};
                        overrides.level2TargetByLabel[label] = row.targetFieldOverrides || {};
                    });
                }

            // Level 3 overrides
                if (Array.isArray(cfg.level3)) {
                    cfg.level3.forEach((row) => {
                        const label = row && row.label ? row.label : '';
                        if (!label) return;
                        overrides.level3ParentByLabel[label] = row.parentFieldOverrides || {};
                        overrides.level3NestedByLabel[label] = row.nestedChildFieldOverrides || {};
                    });
                }

                // Product Package Section overrides (keyed by section id)
                if (Array.isArray(cfg.productPackageSections)) {
                    cfg.productPackageSections.forEach((sec) => {
                        const secId = sec && sec.id ? sec.id : '';
                        if (!secId) return;
                        overrides.productPackageSectionsById[secId] = sec.fieldOverrides || {};
                    });
                }

                // Loan Section overrides (keyed by section id)
                if (Array.isArray(cfg.loanSections)) {
                    cfg.loanSections.forEach((sec) => {
                        const secId = sec && sec.id ? sec.id : '';
                        if (!secId) return;
                        overrides.loanSectionsById[secId] = sec.fieldOverrides || {};
                    });
                }

                this.overrides = overrides;
                this.configOverridesReady = true;
            } catch (e) {
                this.overrides = {
                    productPackage: {},
                    loan: {},
                    level1ByLabel: {},
                    level2JunctionByLabel: {},
                    level2TargetByLabel: {},
                    level3ParentByLabel: {},
                    level3NestedByLabel: {},
                    productPackageSectionsById: {},
                    loanSectionsById: {}
                };
                this.configOverridesReady = false;
            }
        } else if (error) {
            this.configOverridesReady = false;
        }
    }

    // -----------------------------
    // ACTION MENU HANDLER

    handleActionSelect(event) {
        const selectedAction = event.detail.value;

        switch (selectedAction) {
            case 'toggle':
                this.handleToggleView();
                break;
            case 'refresh':
                this.handleRefresh();
                break;
            case 'analyze_ai':
                this.handleAnalyzeWithAI();
                break;
            case 'generate':
                this.handleGenerateOverview();
                break;
            default:
                break;
        }
    }

    // -----------------------------
    // Generate PDF Overview
    // -----------------------------
    handleGenerateOverview() {
        if (!this.recordId) {
            return;
        }

        // Build the Aura app URL with the Product Package ID
        // Uses LoanMomentumPrintApp which hosts the loanMomentumPrint LWC
        const printAppUrl = `/c/LoanMomentumPrintApp.app?id=${this.recordId}`;

        // Open in a new tab
        window.open(printAppUrl, '_blank');
    }

    // -----------------------------
    // AI Analysis handler
    // -----------------------------
    handleAnalyzeWithAI() {
        if (!this.recordId) {
            return;
        }

        // Open the AI Analysis modal
        this.isAIModalOpen = true;

        // Use the template's query selector to access the child component and call openModal
        const aiModal = this.template.querySelector('c-loan-momentum-a-i-analysis');
        if (aiModal) {
            aiModal.openModal();
        }
    }

    // -----------------------------
    // Refresh / sync handler
    // -----------------------------
    handleRefresh() {
        // If no record, or we are already busy, do nothing
        if (!this.recordId || this.isBusy) {
            return;
        }

        // Immediately go into a "sending" state
        this.isRefreshing = true;
        this.lastRefreshStatus = 'BUILDING';
        this.lastErrorMessage = null;

        refreshLoanMomentum({ productPackageId: this.recordId })
            .then(() => {
                const promises = [];

                // Refresh status so we pick up BUILDING/READY/FAILED from Apex
                if (this.wiredStatusResult) {
                    promises.push(refreshApex(this.wiredStatusResult));
                }
                // Refresh data so we pick up any freshly cached pairs
                if (this.wiredDataResult) {
                    promises.push(refreshApex(this.wiredDataResult));
                }

                return Promise.all(promises).catch(() => {
                    // ignore refresh errors - UI should still show something
                });
            })
            .then(() => {
                // Start polling until status is no longer BUILDING
                this.startStatusPolling();
            })
            .catch((err) => {
                this.lastRefreshStatus = 'FAILED';
                const msgs = this._reduceErrors(err);
                this.lastErrorMessage = msgs.length > 0
                    ? msgs.join('; ')
                    : 'Unexpected error while enqueuing sync.';
            })
            .finally(() => {
                // Stop "API in flight" flag;
                this.isRefreshing = false;
            });
    }

    // -----------------------------
    // Status polling helpers
    // -----------------------------
    startStatusPolling() {
        // no status wire result yet or already polling - do nothing
        if (!this.wiredStatusResult || this.statusPollHandle) {
            return;
        }

        // Poll every 3 seconds while status is BUILDING
        this.statusPollHandle = window.setInterval(() => {
            if (!this.wiredStatusResult) {
                this.clearStatusPolling();
                return;
            }

            refreshApex(this.wiredStatusResult)
                .then(() => {
                    const { data } = this.wiredStatusResult || {};
                    if (data) {
                        this.lastRefreshStatus = data.status;
                        this.lastErrorMessage = data.errorMessage;
                        this.lastBuiltOn = data.lastBuiltOn;
                    }

                    // Once status is no longer BUILDING, stop polling and refresh pairs once
                    if (this.lastRefreshStatus !== 'BUILDING') {
                        this.clearStatusPolling();

                        if (this.wiredDataResult) {
                            return refreshApex(this.wiredDataResult).catch(() => {
                                // ignore
                            });
                        }
                    }

                    return null;
                })
                .catch(() => {
                    // On any polling error, just stop; UI will show last known state
                    this.clearStatusPolling();
                });
        }, 3000);
    }

    clearStatusPolling() {
        if (this.statusPollHandle) {
            window.clearInterval(this.statusPollHandle);
            this.statusPollHandle = null;
        }
    }

    // -----------------------------
    // Helper: apply label/help overrides
    // -----------------------------
    decorateFieldWithOverride(level, sectionLabel, field) {
        if (!field) {
            return field;
        }

        const f = { ...field }; // clone so we don't mutate Apex data

        if (!this.overrides) {
            f.displayLabel = f.label;
            return f;
        }

        let map;

        switch (level) {
            case 'productPackage':
                map = this.overrides.productPackage || {};
                break;
            case 'loan':
                map = this.overrides.loan || {};
                break;
            case 'level1':
                map =
                    (sectionLabel &&
                        this.overrides.level1ByLabel &&
                        this.overrides.level1ByLabel[sectionLabel]) ||
                    {};
                break;
            case 'level2-junction':
                map =
                    (sectionLabel &&
                        this.overrides.level2JunctionByLabel &&
                        this.overrides.level2JunctionByLabel[sectionLabel]) ||
                    {};
                break;
            case 'level2-target':
                map =
                    (sectionLabel &&
                        this.overrides.level2TargetByLabel &&
                        this.overrides.level2TargetByLabel[sectionLabel]) ||
                    {};
                break;
            case 'level3-parent':
                map =
                    (sectionLabel &&
                        this.overrides.level3ParentByLabel &&
                        this.overrides.level3ParentByLabel[sectionLabel]) ||
                    {};
                break;
         case 'level3-nested':
                map =
                    (sectionLabel &&
                        this.overrides.level3NestedByLabel &&
                        this.overrides.level3NestedByLabel[sectionLabel]) ||
                    {};
                break;
            case 'ppSection':
                map =
                    (sectionLabel &&
                        this.overrides.productPackageSectionsById &&
                        this.overrides.productPackageSectionsById[sectionLabel]) ||
                    {};
                break;
            case 'loanSection':
                map =
                    (sectionLabel &&
                        this.overrides.loanSectionsById &&
                        this.overrides.loanSectionsById[sectionLabel]) ||
                    {};
                break;
            default:
                map = {};
        }

        const apiName = f.apiName;
        const ov = apiName && map ? map[apiName] : null;

        if (ov) {
            if (ov.label) {
                f.displayLabel = ov.label;
            }
            if (ov.helpText) {
                f.helpText = ov.helpText;
            }
        }

        // Fallback to original label if no override
        if (!f.displayLabel) {
            f.displayLabel = f.label;
        }

        return f;
    }

    // -----------------------------
    // Normalize data from Apex
    // -----------------------------
    normalizePairs(sourcePairs) {
        const showAll = this.showAllFields;

        // Filter out pairs where isVisible === false (hidden by sectionVisibility rules)
        const visiblePairs = (sourcePairs || []).filter((pair) => pair.isVisible !== false);

        return visiblePairs.map((pair) => {
            const hasExistingLoan = !!pair.existingLoanId;

            // Loan-level fields:
            // - apply overrides
            // - hide rows where existing & proposed are both empty
            const rawLoanFields = pair.fields || [];
            const fields = rawLoanFields
                .map((f) => this.decorateFieldWithOverride('loan', null, f))
                .filter((f) => {
                    const ex = (f.existingValue || '').trim();
                    const pr = (f.proposedValue || '').trim();
                    return ex !== '' || pr !== '';
                });

            // Optional: product package fields, if Apex provides them
            const rawProductPackageFields = pair.productPackageFields || [];
            const productPackageFields = rawProductPackageFields.map((f) =>
                this.decorateFieldWithOverride('productPackage', null, f)
            );

            // Loan-level differences from fields (plus existing flag if Apex set it)
            const loanHasDifferences =
                fields.some((f) => f && f.isDifferent) ||
                pair.hasDifferences === true;

            // Level-1 / Level-2 sections
            // Filter out sections where isVisible === false
            const rawSections = (pair.level1Sections || []).filter((section) => section.isVisible !== false);
            const level1Sections = rawSections.map((section) => {
                const existingAll = section.existingRecords || [];
                const proposedAll = section.proposedRecords || [];

                const hasExistingAny = existingAll.length > 0;
                const hasProposedAny = proposedAll.length > 0;

                const hasChangeFlagDefined =
                    existingAll.concat(proposedAll).some(
                        (r) =>
                            r &&
                            Object.prototype.hasOwnProperty.call(r, 'isChanged')
                    );

                let existingFiltered = existingAll;
                let proposedFiltered = proposedAll;
                let hasAnyChangedRecord = false;

                if (hasChangeFlagDefined) {
                    hasAnyChangedRecord =
                        existingAll.some((r) => r && r.isChanged) ||
                        proposedAll.some((r) => r && r.isChanged) ||
                        section.hasDifferences === true;

                    if (!showAll) {
                        existingFiltered = existingAll.filter(
                            (r) => r && r.isChanged
                        );
                        proposedFiltered = proposedAll.filter(
                            (r) => r && r.isChanged
                        );
                    }
                } else {
                    hasAnyChangedRecord =
                        hasExistingAny ||
                        hasProposedAny ||
                        section.hasDifferences === true;

                    if (!showAll) {
                        existingFiltered = existingAll;
                        proposedFiltered = proposedAll;
                    }
                }

                const showSection = showAll
                    ? hasExistingAny || hasProposedAny
                    : hasAnyChangedRecord;

                const sectionLabel = section.label || section.sectionLabel || '';

                const existingWithOverrides = existingFiltered.map((rec) => ({
                    ...rec,
                    fields: (rec.fields || [])
                        .map((f) => {
                            const decorated = this.decorateFieldWithOverride(
                                'level1',
                                sectionLabel,
                                f
                            );
                            // Add valueClass for change highlighting (same as Level 4 collateral)
                            return {
                                ...decorated,
                                valueClass: f.isChanged ? 'lmv-subrecord__value lmv-subrecord__value--changed' : 'lmv-subrecord__value'
                            };
                        })
                        // hide level-1/2 field rows where value is empty (existing side)
                        .filter((f) => (f.value || '').trim() !== '')
                }));

                const proposedWithOverrides = proposedFiltered.map((rec) => ({
                    ...rec,
                    fields: (rec.fields || [])
                        .map((f) => {
                            const decorated = this.decorateFieldWithOverride(
                                'level1',
                                sectionLabel,
                                f
                            );
                            // Add valueClass for change highlighting (same as Level 4 collateral)
                            return {
                                ...decorated,
                                valueClass: f.isChanged ? 'lmv-subrecord__value lmv-subrecord__value--changed' : 'lmv-subrecord__value'
                            };
                        })
                        // hide level-1/2 field rows where value is empty (proposed side)
                        .filter((f) => (f.value || '').trim() !== '')
                }));

                return {
                    ...section,
                    hasExisting: hasExistingAny,
                    hasProposed: hasProposedAny,
                    showSection,
                    existingRecords: existingWithOverrides,
                    proposedRecords: proposedWithOverrides
                };
            });

            // =========================================
            // LEVEL 3 SECTIONS (SEPARATE FROM LEVEL 1/2)
            // =========================================
            // Filter out sections where isVisible === false
            const rawLevel3Sections = (pair.level3Sections || []).filter((section3) => section3.isVisible !== false);
            const level3Sections = rawLevel3Sections.map((section3) => {
                const existingAll = section3.existingRecords || [];
                const proposedAll = section3.proposedRecords || [];

                const hasExistingAny = existingAll.length > 0;
                const hasProposedAny = proposedAll.length > 0;

                // Determine if section has changes
                const hasAnyChangedRecord =
                    existingAll.some((r) => r && r.isChanged) ||
                    proposedAll.some((r) => r && r.isChanged) ||
                    section3.hasDifferences === true;

                // Filter based on showAll toggle
                let existingFiltered = existingAll;
                let proposedFiltered = proposedAll;

                if (!showAll) {
                    existingFiltered = existingAll.filter((r) => r && r.isChanged);
                    proposedFiltered = proposedAll.filter((r) => r && r.isChanged);
                }

                const showSection = showAll
                    ? hasExistingAny || hasProposedAny
                    : hasAnyChangedRecord;

                const sectionLabel = section3.label || '';

                // Decorate existing parent records and their nested children
                const existingWithOverrides = existingFiltered.map((parentRec) => {
                    const decoratedFields = (parentRec.fields || [])
                        .map((f) => this.decorateFieldWithOverride('level3-parent', sectionLabel, f))
                        .filter((f) => (f.value || '').trim() !== '');

                    const decoratedNested = (parentRec.nestedChildren || []).map((nested) => ({
                        ...nested,
                        fields: (nested.fields || [])
                            .map((nf) => this.decorateFieldWithOverride('level3-nested', sectionLabel, nf))
                            .filter((nf) => (nf.value || '').trim() !== '')
                    }));

                    return {
                        ...parentRec,
                        fields: decoratedFields,
                        nestedChildren: decoratedNested,
                        hasNestedChildren: decoratedNested.length > 0
                    };
                });

                // Decorate proposed parent records and their nested children
                const proposedWithOverrides = proposedFiltered.map((parentRec) => {
                    const decoratedFields = (parentRec.fields || [])
                        .map((f) => this.decorateFieldWithOverride('level3-parent', sectionLabel, f))
                        .filter((f) => (f.value || '').trim() !== '');

                    const decoratedNested = (parentRec.nestedChildren || []).map((nested) => ({
                        ...nested,
                        fields: (nested.fields || [])
                            .map((nf) => this.decorateFieldWithOverride('level3-nested', sectionLabel, nf))
                            .filter((nf) => (nf.value || '').trim() !== '')
                    }));

                    return {
                        ...parentRec,
                        fields: decoratedFields,
                        nestedChildren: decoratedNested,
                        hasNestedChildren: decoratedNested.length > 0
                    };
                });

                return {
                    ...section3,
                    hasExisting: hasExistingAny,
                    hasProposed: hasProposedAny,
                    showSection,
                    existingRecords: existingWithOverrides,
                    proposedRecords: proposedWithOverrides
                };
            });

            // =========================================
            // LEVEL 4 SECTIONS (Collateral)
            // =========================================
            const rawLevel4Sections = (pair.level4Sections || []).filter((section4) => section4.isVisible !== false);
            const level4Sections = rawLevel4Sections.map((section4) => {
                const existingAll = section4.existingRecords || [];
                const proposedAll = section4.proposedRecords || [];

                const hasExistingAny = existingAll.length > 0;
                const hasProposedAny = proposedAll.length > 0;

                // Determine if section has changes
                const hasAnyChangedRecord =
                    existingAll.some((r) => r && r.isChanged) ||
                    proposedAll.some((r) => r && r.isChanged) ||
                    section4.hasDifferences === true;

                // Filter based on showAll toggle
                let existingFiltered = existingAll;
                let proposedFiltered = proposedAll;

                if (!showAll) {
                    existingFiltered = existingAll.filter((r) => r && r.isChanged);
                    proposedFiltered = proposedAll.filter((r) => r && r.isChanged);
                }

                const showSection = showAll
                    ? hasExistingAny || hasProposedAny
                    : hasAnyChangedRecord;

                // Decorate pledge records (add hasFlags for template iteration)
                const decoratePledgeRecords = (records) => {
                    return records.map((pledgeRec) => {
                        // Decorate pledge fields
                        const decoratedPledgeFields = (pledgeRec.fields || [])
                            .filter((f) => (f.value || '').toString().trim() !== '')
                            .map((f) => ({
                                ...f,
                                displayLabel: f.displayLabel || f.label || f.apiName
                            }));

                        // Decorate collateral record
                        let decoratedCollateral = null;
                        if (pledgeRec.collateral) {
                            const coll = pledgeRec.collateral;
                            const decoratedCollFields = (coll.fields || [])
                                .filter((f) => (f.value || '').toString().trim() !== '')
                                .map((f) => ({
                                    ...f,
                                    displayLabel: f.displayLabel || f.label || f.apiName,
                                    valueClass: f.isChanged ? 'lmv-subrecord__value lmv-subrecord__value--changed' : 'lmv-subrecord__value'
                                }));

                            // Decorate owners
                            const decoratedOwners = (coll.owners || []).map((owner) => ({
                                ...owner,
                                fields: (owner.fields || [])
                                    .filter((f) => (f.value || '').toString().trim() !== '')
                                    .map((f) => ({
                                        ...f,
                                        displayLabel: f.displayLabel || f.label || f.apiName
                                    }))
                            }));

                            // Decorate assets (flattened from groups - groups are just junction records)
                            // The "groups" array now contains Asset Collaterals directly
                            const decoratedGroups = (coll.groups || []).map((asset) => {
                                const decoratedAssetFields = (asset.fields || [])
                                    .filter((f) => (f.value || '').toString().trim() !== '')
                                    .map((f) => ({
                                        ...f,
                                        displayLabel: f.displayLabel || f.label || f.apiName,
                                        valueClass: f.isChanged ? 'lmv-nested-child__value lmv-nested-child__value--changed' : 'lmv-nested-child__value'
                                    }));

                                // Decorate valuations under asset (children are now valuations directly)
                                const decoratedValuations = (asset.children || []).map((val) => ({
                                    ...val,
                                    fields: (val.fields || [])
                                        .filter((f) => (f.value || '').toString().trim() !== '')
                                        .map((f) => ({
                                            ...f,
                                            displayLabel: f.displayLabel || f.label || f.apiName
                                        }))
                                }));

                                return {
                                    ...asset,
                                    fields: decoratedAssetFields,
                                    children: decoratedValuations,
                                    hasChildren: decoratedValuations.length > 0,
                                    childrenLabel: asset.childrenLabel || 'Valuations'
                                };
                            });

                            // Decorate valuations
                            const decoratedValuations = (coll.valuations || []).map((val) => ({
                                ...val,
                                fields: (val.fields || [])
                                    .filter((f) => (f.value || '').toString().trim() !== '')
                                    .map((f) => ({
                                        ...f,
                                        displayLabel: f.displayLabel || f.label || f.apiName
                                    }))
                            }));

                            decoratedCollateral = {
                                ...coll,
                                fields: decoratedCollFields,
                                owners: decoratedOwners,
                                groups: decoratedGroups,
                                valuations: decoratedValuations,
                                hasOwners: decoratedOwners.length > 0,
                                hasGroups: decoratedGroups.length > 0,
                                hasValuations: decoratedValuations.length > 0
                            };
                        }

                        return {
                            ...pledgeRec,
                            fields: decoratedPledgeFields,
                            collateral: decoratedCollateral
                        };
                    });
                };

                return {
                    ...section4,
                    showSection,
                    hasExisting: hasExistingAny,
                    hasProposed: proposedFiltered.length > 0,
                    hasExistingRecords: existingFiltered.length > 0,
                    existingRecords: decoratePledgeRecords(existingFiltered),
                    proposedRecords: decoratePledgeRecords(proposedFiltered)
                };
            });

            // ========================================
            // LOAN SECTIONS (grouped loan fields with comparison)
            // ========================================
            const rawLoanSections = pair.loanSections || [];
            
            // Sort by displayIndex, then filter out hidden sections
            const sortedLoanSections = [...rawLoanSections]
                .filter((sec) => sec.isVisible !== false)
                .sort((a, b) => {
                    const aIdx = a.displayIndex != null ? a.displayIndex : 999;
                    const bIdx = b.displayIndex != null ? b.displayIndex : 999;
                    return aIdx - bIdx;
                });

            const loanSections = sortedLoanSections.map((sec) => {
                const sectionId = sec.id || '';
                const secFields = (sec.fields || [])
                    .map((f) => this.decorateFieldWithOverride('loanSection', sectionId, f))
                    .filter((f) => {
                        const ex = (f.existingValue || '').trim();
                        const pr = (f.proposedValue || '').trim();
                        return ex !== '' || pr !== '';
                    });

                const secHasDifferences = secFields.some((f) => f && f.isDifferent) || sec.hasDifferences === true;

                // Determine if section should be shown based on toggle
                const showSection = showAll ? secFields.length > 0 : secHasDifferences;

                return {
                    ...sec,
                    fields: secFields,
                    hasFields: secFields.length > 0,
                    hasDifferences: secHasDifferences,
                    showSection
                };
            });

            // ========================================
            // CHILD LOANS SECTIONS (Limits/Sub-Limits)
            // ========================================
            const rawChildLoansSections = (pair.childLoansSections || []).filter(
                (clSec) => clSec.isVisible !== false
            );

            const childLoansSections = rawChildLoansSections.map((clSection) => {
                // Process each child loan pair within this section
                const rawPairs = clSection.childLoanPairs || [];
                const childLoanPairs = rawPairs.map((childPair) => {
                    const hasExistingChildLoan = !!childPair.existingLoanId;

                    // Decorate child loan fields
                    const childFields = (childPair.fields || [])
                        .filter((f) => {
                            const ex = (f.existingValue || '').trim();
                            const pr = (f.proposedValue || '').trim();
                            return ex !== '' || pr !== '';
                        });

                    // Process Level 1 sections for this child loan
                    const rawChildL1 = (childPair.level1Sections || []).filter(
                        (l1) => l1.isVisible !== false
                    );

                    const childLevel1Sections = rawChildL1.map((l1Section) => {
                        const existingAll = l1Section.existingRecords || [];
                        const proposedAll = l1Section.proposedRecords || [];

                        const hasExistingAny = existingAll.length > 0;
                        const hasProposedAny = proposedAll.length > 0;

                        // Filter based on showAll toggle
                        let existingFiltered = existingAll;
                        let proposedFiltered = proposedAll;

                        const hasAnyChangedRecord =
                            existingAll.some((r) => r && r.isChanged) ||
                            proposedAll.some((r) => r && r.isChanged) ||
                            l1Section.hasDifferences === true;

                        if (!showAll) {
                            existingFiltered = existingAll.filter((r) => r && r.isChanged);
                            proposedFiltered = proposedAll.filter((r) => r && r.isChanged);
                        }

                        const showSection = showAll
                            ? hasExistingAny || hasProposedAny
                            : hasAnyChangedRecord;

                        // Decorate records - filter out empty field values
                        const existingWithOverrides = existingFiltered.map((rec) => ({
                            ...rec,
                            fields: (rec.fields || []).filter(
                                (f) => (f.value || '').trim() !== ''
                            )
                        }));

                        const proposedWithOverrides = proposedFiltered.map((rec) => ({
                            ...rec,
                            fields: (rec.fields || []).filter(
                                (f) => (f.value || '').trim() !== ''
                            )
                        }));

                        return {
                            ...l1Section,
                            hasExisting: hasExistingAny,
                            hasProposed: hasProposedAny,
                            showSection,
                            existingRecords: existingWithOverrides,
                            proposedRecords: proposedWithOverrides
                        };
                    });

                    // Build table class - add --single modifier when no existing loan
                    const tableClass = hasExistingChildLoan
                        ? 'lmv-table lmv-table--childloan'
                        : 'lmv-table lmv-table--childloan lmv-table--childloan-single';

                    // Determine if card should be shown (always show in showAll mode, or if has differences)
                    const shouldShowCard = showAll || childPair.hasDifferences === true;

                    // Process nested child loans (sub-limits) with same logic as parent limits
                    const rawNestedChildLoans = childPair.nestedChildLoans || [];
                    const processedNestedChildLoans = rawNestedChildLoans.map((nestedPair) => {
                        // Filter empty fields for sub-limit
                        const nestedFields = (nestedPair.fields || [])
                            .filter((f) => {
                                const ex = (f.existingValue || '').trim();
                                const pr = (f.proposedValue || '').trim();
                                return ex !== '' || pr !== '';
                            });

                        // Process Level 1 sections for sub-limit (borrowing structure)
                        const rawNestedL1 = (nestedPair.level1Sections || []).filter(
                            (l1) => l1.isVisible !== false
                        );

                        const nestedLevel1Sections = rawNestedL1.map((l1Section) => {
                            const existingAll = l1Section.existingRecords || [];
                            const proposedAll = l1Section.proposedRecords || [];

                            const hasExistingAny = existingAll.length > 0;
                            const hasProposedAny = proposedAll.length > 0;

                            let existingFiltered = existingAll;
                            let proposedFiltered = proposedAll;

                            const hasAnyChangedRecord =
                                existingAll.some((r) => r && r.isChanged) ||
                                proposedAll.some((r) => r && r.isChanged) ||
                                l1Section.hasDifferences === true;

                            if (!showAll) {
                                existingFiltered = existingAll.filter((r) => r && r.isChanged);
                                proposedFiltered = proposedAll.filter((r) => r && r.isChanged);
                            }

                            const showSection = showAll
                                ? hasExistingAny || hasProposedAny
                                : hasAnyChangedRecord;

                            // Filter out empty field values
                            const existingWithOverrides = existingFiltered.map((rec) => ({
                                ...rec,
                                fields: (rec.fields || []).filter(
                                    (f) => (f.value || '').trim() !== ''
                                )
                            }));

                            const proposedWithOverrides = proposedFiltered.map((rec) => ({
                                ...rec,
                                fields: (rec.fields || []).filter(
                                    (f) => (f.value || '').trim() !== ''
                                )
                            }));

                            return {
                                ...l1Section,
                                hasExisting: hasExistingAny,
                                hasProposed: hasProposedAny,
                                showSection,
                                existingRecords: existingWithOverrides,
                                proposedRecords: proposedWithOverrides
                            };
                        });

                        const nestedShouldShowCard = showAll || nestedPair.hasDifferences === true;

                        return {
                            ...nestedPair,
                            shouldShowCard: nestedShouldShowCard,
                            fields: nestedFields,
                            level1Sections: nestedLevel1Sections
                        };
                    });

                    return {
                        ...childPair,
                        hasExistingChildLoan,
                        tableClass,
                        shouldShowCard,
                        fields: childFields,
                        level1Sections: childLevel1Sections,
                        nestedChildLoans: processedNestedChildLoans
                    };
                });

                // Determine if section should be shown - hide section if all cards are filtered out
                const shouldShowSection = childLoanPairs.some(pair => pair.shouldShowCard === true);

                return {
                    ...clSection,
                    childLoanPairs,
                    shouldShowSection
                };
            });

            // IMPORTANT: carry loanInstructionalText through the mapping
            return {
                ...pair,
                hasExistingLoan,
                hasNoExistingLoan: !hasExistingLoan,
                loanInstructionalText: pair.loanInstructionalText,
                hasDifferences: loanHasDifferences,
                noDifferences: !loanHasDifferences,
                // decorated fields
                fields,
                productPackageFields,
                level1Sections,
                level3Sections,
                level4Sections,
                loanSections,
                childLoansSections
            };
        });
    }

    // -----------------------------
    // Normalize Product Package data
    // -----------------------------
    normalizeProductPackage(rawPP) {
        if (!rawPP) {
            return null;
        }

        // Check if the root PP is hidden by sectionVisibility
        const isVisible = rawPP.isVisible !== false;

        const rawFields = rawPP.fields || [];

        // Apply overrides and filter empty values
        const fields = rawFields
            .map((f) => this.decorateFieldWithOverride('productPackage', null, f))
            .filter((f) => {
                const val = (f.value || '').trim();
                return val !== '';
            });

        // ========================================
        // PRODUCT PACKAGE SECTIONS
        // ========================================
        const rawSections = rawPP.sections || [];
        
        // Sort by displayIndex, then filter out hidden sections
        const sortedSections = [...rawSections]
            .filter((sec) => sec.isVisible !== false)
            .sort((a, b) => {
                const aIdx = a.displayIndex != null ? a.displayIndex : 999;
                const bIdx = b.displayIndex != null ? b.displayIndex : 999;
                return aIdx - bIdx;
            });

        const sections = sortedSections.map((sec) => {
            const sectionId = sec.id || '';

            if (sec.sectionType === 'fields') {
                // PP fields grouped into a section
                const secFields = (sec.fields || [])
                    .map((f) => this.decorateFieldWithOverride('ppSection', sectionId, f))
                    .filter((f) => (f.value || '').trim() !== '');

                return {
                    ...sec,
                    fields: secFields,
                    hasFields: secFields.length > 0,
                    isFieldsType: true,
                    isRelatedType: false
                };
            } else if (sec.sectionType === 'related') {
                // Child records from related object
                const relatedRecords = (sec.relatedRecords || []).map((rec) => {
                    const recFields = (rec.fields || [])
                        .map((f) => this.decorateFieldWithOverride('ppSection', sectionId, f))
                        .filter((f) => (f.value || '').trim() !== '');

                    return {
                        ...rec,
                        fields: recFields,
                        hasFields: recFields.length > 0
                    };
                });

                return {
                    ...sec,
                    relatedRecords,
                    hasRecords: relatedRecords.length > 0,
                    isFieldsType: false,
                    isRelatedType: true
                };
            }

            // Unknown section type - pass through
            return {
                ...sec,
                isFieldsType: false,
                isRelatedType: false
            };
        });

        // Filter out sections with no content
        const visibleSections = sections.filter((sec) => {
            if (sec.isFieldsType) return sec.hasFields;
            if (sec.isRelatedType) return sec.hasRecords;
            return false;
        });

        return {
            ...rawPP,
            fields,
            hasFields: fields.length > 0,
            sections: visibleSections,
            hasSections: visibleSections.length > 0,
            isVisible
        };
    }

    // -----------------------------
    // Toggle "Show All" / "Show Changes"
    // -----------------------------
    handleToggleView() {
        this.showAllFields = !this.showAllFields;
        this.pairs = this.normalizePairs(this.rawPairs);
        this.productPackage = this.normalizeProductPackage(this.rawProductPackage);
    }
}