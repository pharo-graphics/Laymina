"
I bid `LmGridLayout`: fit 1 for fewer than 3 nodes or no edge, 0.1 otherwise, since a grid ignores the edges: I always bid, so that a basket filled by every selector is never empty. My cost is the nodes. See `LmLayoutSelector` for what selectors share and how fits compare.

## Examples

```
LmGridLayoutSelector instanceDefault
```
"
Class {
	#name : 'LmGridLayoutSelector',
	#superclass : 'LmLayoutSelector',
	#category : 'Laymina-Advisor-Advisor',
	#package : 'Laymina-Advisor',
	#tag : 'Advisor'
}

{ #category : 'bidding' }
LmGridLayoutSelector >> bidOn: aBasket [

	| profile |
	profile := aBasket profile.
	profile size < 3 ifTrue: [ ^ self bid: 1 because: 'fewer than 3 nodes: nothing to arrange but their places' on: aBasket ].
	profile maximumDegree = 0 ifTrue: [ ^ self bid: 1 because: 'no edge: nodes only need places' on: aBasket ].
	self bid: 0.1 because: 'a grid ignores the edges' on: aBasket
]

{ #category : 'bidding' }
LmGridLayoutSelector >> costFor: aProfile [
	"One step per node."

	^ aProfile size
]

{ #category : 'accessing' }
LmGridLayoutSelector >> name [

	^ #grid
]

{ #category : 'accessing' }
LmGridLayoutSelector >> newLayout [

	^ LmGridLayout new
]
