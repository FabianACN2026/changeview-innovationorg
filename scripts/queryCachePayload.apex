// Query sample cache data to understand structure
List<Loan_Momentum_Cache__c> caches = [
    SELECT Id, Cache_Payload__c, Cache_Type__c, Status__c, Last_Built_On__c
    FROM Loan_Momentum_Cache__c
    WHERE Status__c = 'Success'
    ORDER BY Last_Built_On__c DESC
    LIMIT 1
];

if (!caches.isEmpty()) {
    System.debug('=== CACHE RECORD FOUND ===');
    System.debug('Id: ' + caches[0].Id);
    System.debug('Cache_Type__c: ' + caches[0].Cache_Type__c);
    System.debug('Status__c: ' + caches[0].Status__c);
    System.debug('Last_Built_On__c: ' + caches[0].Last_Built_On__c);
    System.debug('=== CACHE PAYLOAD (first 5000 chars) ===');

    String payload = caches[0].Cache_Payload__c;
    if (payload != null) {
        Integer length = Math.min(5000, payload.length());
        System.debug(payload.substring(0, length));
        System.debug('=== TOTAL PAYLOAD LENGTH: ' + payload.length() + ' chars ===');
    } else {
        System.debug('Payload is NULL');
    }
} else {
    System.debug('=== NO CACHE RECORDS FOUND ===');
}
