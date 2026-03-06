public with sharing class LoanMomentumConfigController {

    // Wrapper used by LWC to load/save JSON
    // ConfigJson2 stores level3, level4, childLoans sections
    public class ConfigWrapper {
        @AuraEnabled public String configJson;
        @AuraEnabled public String configJson2;
    }

    // ----------------------------------------
    // LOAD CONFIG
    // ----------------------------------------
    @AuraEnabled(cacheable=true)
    public static ConfigWrapper getConfig() {
        ConfigWrapper wrapper = new ConfigWrapper();
        String jsonFromDb;
        String json2FromDb;

        try {
            Loan_Momentum_Config__c cfg = [
                SELECT Id, ConfigJson__c, ConfigJson2__c
                FROM Loan_Momentum_Config__c
                WITH SECURITY_ENFORCED
                LIMIT 1
            ];
            jsonFromDb = cfg.ConfigJson__c;
            json2FromDb = cfg.ConfigJson2__c;
        } catch (System.QueryException e) {
            // WITH SECURITY_ENFORCED throws QueryException on FLS violation or no records
            jsonFromDb = null;
            json2FromDb = null;
        }

        if (String.isBlank(jsonFromDb)) {
            jsonFromDb = getDefaultConfigJson();
        }

        wrapper.configJson = jsonFromDb;
        wrapper.configJson2 = json2FromDb;
        return wrapper;
    }

    // ----------------------------------------
    // SAVE CONFIG
    // ----------------------------------------
    @AuraEnabled
    public static void saveConfig(String configJson) {
        try {
            saveConfigWithExtension(configJson, null);
        } catch (AuraHandledException e) {
            throw e;
        } catch (System.QueryException e) {
            throw new AuraHandledException('Insufficient field-level permissions. Contact your administrator.');
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in saveConfig: ' + e.getMessage() + '\n' + e.getStackTraceString());
            throw new AuraHandledException('An unexpected error occurred. Please try again or contact your administrator.');
        }
    }

    // ----------------------------------------
    // SAVE CONFIG WITH EXTENSION (both fields)
    // ----------------------------------------
    @AuraEnabled
    public static void saveConfigWithExtension(String configJson, String configJson2) {
        if (String.isBlank(configJson)) return;

        try {
            Loan_Momentum_Config__c cfg;

            try {
                cfg = [
                    SELECT Id, ConfigJson__c, ConfigJson2__c
                    FROM Loan_Momentum_Config__c
                    WITH SECURITY_ENFORCED
                    LIMIT 1
                ];
            } catch (System.QueryException e) {
                cfg = new Loan_Momentum_Config__c();
            }

            cfg.ConfigJson__c = configJson;
            cfg.ConfigJson2__c = configJson2;

            // CRUD check before DML
            if (cfg.Id != null) {
                if (!Schema.sObjectType.Loan_Momentum_Config__c.isUpdateable()) {
                    throw new AuraHandledException('Insufficient permissions to update configuration.');
                }
            } else {
                if (!Schema.sObjectType.Loan_Momentum_Config__c.isCreateable()) {
                    throw new AuraHandledException('Insufficient permissions to create configuration.');
                }
            }

            upsert cfg;
        } catch (AuraHandledException e) {
            throw e;
        } catch (System.QueryException e) {
            throw new AuraHandledException('Insufficient field-level permissions. Contact your administrator.');
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in saveConfigWithExtension: ' + e.getMessage() + '\n' + e.getStackTraceString());
            throw new AuraHandledException('An unexpected error occurred. Please try again or contact your administrator.');
        }
    }

    // ----------------------------------------
    // DEFAULT CONFIG JSON (fallback)
    // ----------------------------------------
    private static String getDefaultConfigJson() {

        String defaultJson =
            '{' +
            '"productPackage":{"objectApiName":"LLC_BI__Product_Package__c","fields":"Name"},' +
            '"loan":{"objectApiName":"LLC_BI__Loan__c","lookupToProductPackage":"LLC_BI__Product_Package__c","fields":"Name,cm_GFID__c,LLC_BI__Amount__c"},' +
            '"level1":[{"id":"lvl1-1","label":"Borrowing Structure","objectApiName":"LLC_BI__Legal_Entities__c","lookupToLoan":"LLC_BI__Loan__c","fields":"LLC_BI__Borrower_Type__c,LLC_BI__Account__c"}],' +
            '"level2":[{"id":"lvl2-1","label":"LGD","objectApiName":"cm_LGD__c","lookupToLoan":"Loan__c","fields":"cm_LGD_Model__c,cm_Proposed_LGD_Class__c"}]' +
            '}';

        return defaultJson;
    }

    // ----------------------------------------
    // Field picker DTO
    // ----------------------------------------
    public class FieldDescribeDto {
        @AuraEnabled public String apiName;
        @AuraEnabled public String label;
        @AuraEnabled public String dataType;
    }

    // ----------------------------------------
    // Enhanced getObjectFields
    // (Simple fields + Lookup Subfields)
    // ----------------------------------------
    @AuraEnabled(cacheable=true)
    public static List<FieldDescribeDto> getObjectFields(String objectApiName) {
        List<FieldDescribeDto> result = new List<FieldDescribeDto>();

        if (String.isBlank(objectApiName)) return result;

        try {
            Map<String, Schema.SObjectType> globalMap = Schema.getGlobalDescribe();
            Schema.SObjectType sType = globalMap.get(objectApiName);

            // Case-insensitive fallback
            if (sType == null) {
                for (String key : globalMap.keySet()) {
                    if (key != null && key.toLowerCase() == objectApiName.toLowerCase()) {
                        sType = globalMap.get(key);
                        break;
                    }
                }
            }

            if (sType == null) return result;

            Schema.DescribeSObjectResult d = sType.getDescribe();
            Map<String, Schema.SObjectField> fMap = d.fields.getMap();

            // ------------------------
            // 1) Add direct fields
            // ------------------------
            for (String api : fMap.keySet()) {
                Schema.SObjectField fld = fMap.get(api);
                if (fld == null) continue;

                Schema.DescribeFieldResult fd = fld.getDescribe();

                FieldDescribeDto dto = new FieldDescribeDto();
                dto.apiName  = api;
                dto.label    = fd.getLabel();
                dto.dataType = String.valueOf(fd.getType());
                result.add(dto);
            }

            // ------------------------
            // 2) Add lookup subfields
            // ------------------------
            for (String api : fMap.keySet()) {
                Schema.SObjectField fld = fMap.get(api);
                if (fld == null) continue;

                Schema.DescribeFieldResult fd = fld.getDescribe();

                if (fd.getType() != Schema.DisplayType.REFERENCE) continue;

                String relName = fd.getRelationshipName();
                if (String.isBlank(relName)) continue;

                List<Schema.SObjectType> refTo = fd.getReferenceTo();
                if (refTo == null || refTo.isEmpty()) continue;

                // Use first reference target
                Schema.DescribeSObjectResult target = refTo[0].getDescribe();
                Map<String, Schema.SObjectField> targetFields = target.fields.getMap();

                String relLabel = fd.getLabel();
                if (String.isBlank(relLabel)) relLabel = relName;

                // Expand child fields
                for (String childApi : targetFields.keySet()) {
                    Schema.SObjectField childFld = targetFields.get(childApi);
                    if (childFld == null) continue;

                    Schema.DescribeFieldResult childFd = childFld.getDescribe();

                    // Skip nested references (1 level only)
                    if (childFd.getType() == Schema.DisplayType.REFERENCE) continue;

                    FieldDescribeDto dto = new FieldDescribeDto();
                    dto.apiName = relName + '.' + childApi;
                    dto.label   = relLabel + ' \u25B8 ' + childFd.getLabel();
                    dto.dataType = String.valueOf(childFd.getType());
                    result.add(dto);
                }
            }

            // ------------------------
            // Sort by label for UX
            // ------------------------
            result.sort(new Comparator());
        } catch (System.QueryException e) {
            throw new AuraHandledException('Insufficient field-level permissions. Contact your administrator.');
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in getObjectFields: ' + e.getMessage() + '\n' + e.getStackTraceString());
            throw new AuraHandledException('An unexpected error occurred. Please try again or contact your administrator.');
        }

        return result;
    }

    public class Comparator implements System.Comparator<FieldDescribeDto> {
        public Integer compare(FieldDescribeDto a, FieldDescribeDto b) {
            String la = a.label == null ? '' : a.label.toLowerCase();
            String lb = b.label == null ? '' : b.label.toLowerCase();
            return la.compareTo(lb);
        }
    }
}
