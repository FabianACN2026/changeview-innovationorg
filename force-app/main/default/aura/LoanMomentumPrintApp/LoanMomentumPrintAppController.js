({
    doInit: function(component, event, helper) {
        // Get parameters from URL
        var urlParams = new URLSearchParams(window.location.search);
        var recordId = urlParams.get('id') || urlParams.get('recordId');
        var devMode = urlParams.get('devMode') === 'true';

        if (recordId) {
            component.set('v.recordId', recordId);
        }
        component.set('v.devMode', devMode);
    }
})
