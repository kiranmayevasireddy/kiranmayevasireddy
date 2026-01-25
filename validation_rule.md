Validation Rule: Max value must exceed min value

Object: <update with your object name>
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
