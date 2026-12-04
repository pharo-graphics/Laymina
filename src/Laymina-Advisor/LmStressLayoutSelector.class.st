"
I bid `LmStressLayout`: fit 0.4 up to 300 nodes, nothing beyond. My cost is iterations times the nodes squared. See `LmLayoutSelector` for what selectors share and how fits compare.

## Examples

```
LmStressLayoutSelector instanceDefault
```
"
Class {
	#name : 'LmStressLayoutSelector',
	#superclass : 'LmLayoutSelector',
	#category : 'Laymina-Advisor-Advisor',
	#package : 'Laymina-Advisor',
	#tag : 'Advisor'
}

{ #category : 'bidding' }
LmStressLayoutSelector >> bidOn: aBasket [

	aBasket profile size > 300 ifTrue: [ ^ self ].
	self bid: 0.4 because: 'up to 300 nodes: stress gives even edge lengths' on: aBasket
]

{ #category : 'bidding' }
LmStressLayoutSelector >> costFor: aProfile [
	"Iterations times the pairs of nodes: every pass moves each node against all the others."

	^ self newLayout iterations * aProfile size squared
]

{ #category : 'accessing' }
LmStressLayoutSelector >> name [

	^ #stress
]

{ #category : 'accessing' }
LmStressLayoutSelector >> newLayout [

	^ LmStressLayout new
]
