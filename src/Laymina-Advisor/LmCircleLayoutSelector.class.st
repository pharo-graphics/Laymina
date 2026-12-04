"
I bid `LmCircleLayout`: fit 0.9 for a ring (`LmGraphProfile>>isRing`), nothing otherwise. My cost is the nodes and the edges. See `LmLayoutSelector` for what selectors share and how fits compare.

## Examples

```
LmCircleLayoutSelector instanceDefault
```
"
Class {
	#name : 'LmCircleLayoutSelector',
	#superclass : 'LmLayoutSelector',
	#category : 'Laymina-Advisor-Advisor',
	#package : 'Laymina-Advisor',
	#tag : 'Advisor'
}

{ #category : 'bidding' }
LmCircleLayoutSelector >> bidOn: aBasket [

	aBasket profile isRing ifFalse: [ ^ self ].
	self bid: 0.9 because: 'a single cycle: every node on one circle' on: aBasket
]

{ #category : 'bidding' }
LmCircleLayoutSelector >> costFor: aProfile [
	"One pass over the nodes and the edges."

	^ aProfile size + aProfile edgeCount
]

{ #category : 'accessing' }
LmCircleLayoutSelector >> name [

	^ #circle
]

{ #category : 'accessing' }
LmCircleLayoutSelector >> newLayout [

	^ LmCircleLayout new
]
