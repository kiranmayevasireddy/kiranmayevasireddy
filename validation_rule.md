Validation Rule: Max value must exceed min value

Object: Investment_Opportunity__c
Rule Name: Max_Value_Must_Be_Greater_Than_Min_Value

Error Condition Formula:
AND(
  NOT(ISBLANK(Max_Value__c)),
  NOT(ISBLANK(Min_Value__c)),
  Max_Value__c <= Min_Value__c
)

Error Message:
Max Value must be greater than Min Value.

Error Location:
Field: Max_Value__c

Metadata XML (place under Investment_Opportunity__c/validationRules/):
<ValidationRule xmlns="http://soap.sforce.com/2006/04/metadata">
    <active>true</active>
    <description>Ensure Max_Value__c is greater than Min_Value__c.</description>
    <errorConditionFormula>
        AND(
            NOT(ISBLANK(Max_Value__c)),
            NOT(ISBLANK(Min_Value__c)),
            Max_Value__c &lt;= Min_Value__c
        )
    </errorConditionFormula>
    <errorDisplayField>Max_Value__c</errorDisplayField>
    <errorMessage>Max Value must be greater than Min Value.</errorMessage>
</ValidationRule>
