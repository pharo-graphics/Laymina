"
I bid `LmSugiyamaLayout`: fit 0.7 when at most a quarter of the edges go back (`LmGraphProfile>>backEdgeRatio`), 0.35 otherwise, nothing without edges. When most edges point one way and at least a fifth of the edges are long and share an end (`LmGraphProfile>>sharedLongEdgeCount`), I also bid a layout with concentrated edges (`LmSugiyamaLayout>>concentrates:`) at 0.65, just below the plain one, so it comes next when browsing the basket. My cost is sweeps times (nodes + edges times the depth), the bends included. See `LmLayoutSelector` for what selectors share and how fits compare.

## Examples

```
LmLayeredLayoutSelector instanceDefault
```
"
Class {
	#name : 'LmLayeredLayoutSelector',
	#superclass : 'LmLayoutSelector',
	#category : 'Laymina-Advisor-Advisor',
	#package : 'Laymina-Advisor',
	#tag : 'Advisor'
}

{ #category : 'bidding' }
LmLayeredLayoutSelector >> bidConcentratedOn: aBasket [
	"Bid a layered layout with concentrated edges when at least a fifth of the edges are long and share an end: their bends then share trunks and the drawing gets narrower. It bids just below the plain layered layout, which stays the first choice."

	| profile |
	profile := aBasket profile.
	profile backEdgeRatio <= 0.25 ifFalse: [ ^ self ].
	profile sharedLongEdgeCount >= (profile edgeCount / 5) ifFalse: [ ^ self ].
	self
		bid: (self newLayout
			 concentrates: true;
			 yourself)
		fit: 0.65
		because: 'many long edges share an end: concentrated, they share trunks and the drawing is narrower'
		on: aBasket
]

{ #category : 'bidding' }
LmLayeredLayoutSelector >> bidOn: aBasket [

	| profile |
	profile := aBasket profile.
	profile hasEdges ifFalse: [ ^ self ].
	profile backEdgeRatio <= 0.25
		ifTrue: [ self bid: 0.7 because: 'at most a quarter of the edges go back: most edges can point one way' on: aBasket ]
		ifFalse: [ self bid: 0.35 because: 'many edges go back: a layered drawing reverses them' on: aBasket ].
	self bidConcentratedOn: aBasket
]

{ #category : 'bidding' }
LmLayeredLayoutSelector >> costFor: aProfile [
	"Sweeps times the nodes and the bends: an edge gets a bend in each layer it crosses, up to the depth."

	^ self newLayout sweeps * (aProfile size + (aProfile edgeCount * (aProfile depth max: 1)))
]

{ #category : 'accessing' }
LmLayeredLayoutSelector >> name [

	^ #layered
]

{ #category : 'accessing' }
LmLayeredLayoutSelector >> newLayout [

	^ LmSugiyamaLayout new
]
