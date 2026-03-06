<aura:application extends="force:slds">
    <aura:attribute name="recordId" type="String" />
    <aura:attribute name="devMode" type="Boolean" default="false" />

    <aura:handler name="init" value="{!this}" action="{!c.doInit}" />

    <c:loanMomentumPrint recordId="{!v.recordId}" devMode="{!v.devMode}" />
</aura:application>
