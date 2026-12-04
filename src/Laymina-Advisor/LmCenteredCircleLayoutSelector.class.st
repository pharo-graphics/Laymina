"
I bid `LmCenteredCircleLayout`: fit 0.85 when a node is joined to nine tenths of the others at least (`LmGraphProfile>>hasHub`), nothing otherwise. My cost is the nodes and the edges. See `LmLayoutSelector` for what selectors share and how fits compare.

## Examples

```
LmCenteredCircleLayoutSelector instanceDefault
```
"
Class {
	#name : 'LmCenteredCircleLayoutSelector',
	#superclass : 'LmLayoutSelector',
	#category : 'Laymina-Advisor-Advisor',
	#package : 'Laymina-Advisor',
	#tag : 'Advisor'
}

{ #category : 'bidding' }
LmCenteredCircleLayoutSelector >> bidOn: aBasket [

	aBasket profile hasHub ifFalse: [ ^ self ].
	self bid: 0.85 because: 'a hub joined to nine tenths of the other nodes at least goes in the middle' on: aBasket
]

{ #category : 'bidding' }
LmCenteredCircleLayoutSelector >> costFor: aProfile [
	"One pass over the nodes and the edges."

	^ aProfile size + aProfile edgeCount
]

{ #category : 'accessing' }
LmCenteredCircleLayoutSelector >> name [

	^ #centeredCircle
]

{ #category : 'accessing' }
LmCenteredCircleLayoutSelector >> newLayout [

	^ LmCenteredCircleLayout new
]
