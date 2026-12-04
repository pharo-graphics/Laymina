"
I value a bid by its estimated cost (`LmLayoutBid>>cost`): 1 for a free bid, a half at `referenceCost` (a million steps, about a tenth of a second), and less and less beyond, as 1 / (1 + cost / reference). See `LmBidCriterion`.

## Examples

```
LmSpeedCriterion instanceDefault
```

## Design Rationale

- **A smooth decrease, not a threshold**, so that a layout ten times dearer is always worth less, whatever the size of the graph.
"
Class {
	#name : 'LmSpeedCriterion',
	#superclass : 'LmBidCriterion',
	#category : 'Laymina-Advisor-Advisor',
	#package : 'Laymina-Advisor',
	#tag : 'Advisor'
}

{ #category : 'accessing' }
LmSpeedCriterion >> referenceCost [
	"Answer the cost, in elementary steps, at which a bid is half as good as a free one: about a tenth of a second."

	^ 1000000
]

{ #category : 'evaluating' }
LmSpeedCriterion >> valueOf: aBid [
	"Answer 1 for a bid costing nothing, a half at the reference cost, then less and less: 1 / (1 + cost / reference)."

	^ 1 / (1 + (aBid cost / self referenceCost))
]
