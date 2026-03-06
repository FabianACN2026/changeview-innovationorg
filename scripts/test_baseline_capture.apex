LoanMomentumBaselineCaptureAction.CaptureRequest req = new LoanMomentumBaselineCaptureAction.CaptureRequest();
req.proposedLoanId = 'a0iFg0000060KuXIAU';
req.existingLoanId = 'a0i9M000006w7AXQAY';
req.productPackageId = 'a2eFg000001Vat3IAC';

List<LoanMomentumBaselineCaptureAction.CaptureResult> results =
    LoanMomentumBaselineCaptureAction.captureBaselines(new List<LoanMomentumBaselineCaptureAction.CaptureRequest>{req});

System.debug('Success: ' + results[0].success);
System.debug('Message: ' + results[0].message);
System.debug('Collaterals captured: ' + results[0].collateralsCaptured);
System.debug('Asset Collaterals captured: ' + results[0].assetCollateralsCaptured);
System.debug('Covenants captured: ' + results[0].covenantsCaptured);
