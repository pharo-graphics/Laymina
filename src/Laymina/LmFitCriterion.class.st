"
I value a bid by its fit, how well its layout fits the shape of the graph as its selector judged it (`LmLayoutBid>>fit`). See `LmBidCriterion`.

## Examples

```
LmFitCriterion instanceDefault
```
"
Class {
	#name : 'LmFitCriterion',
	#superclass : 'LmBidCriterion',
	#category : 'Laymina-Advisor',
	#package : 'Laymina',
	#tag : 'Advisor'
}

{ #category : 'evaluating' }
LmFitCriterion >> valueOf: aBid [

	^ aBid fit
]
