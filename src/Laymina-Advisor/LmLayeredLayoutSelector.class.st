"
I bid `LmSugiyamaLayout`: fit 0.7 when at most a quarter of the edges go back (`LmGraphProfile>>backEdgeRatio`), 0.35 otherwise, nothing without edges. My cost is sweeps times (nodes + edges times the depth), the bends included. See `LmLayoutSelector` for what selectors share and how fits compare.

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
LmLayeredLayoutSelector >> bidOn: aBasket [

	| profile |
	profile := aBasket profile.
	profile hasEdges ifFalse: [ ^ self ].
	profile backEdgeRatio <= 0.25
		ifTrue: [ self bid: 0.7 because: 'at most a quarter of the edges go back: most edges can point one way' on: aBasket ]
		ifFalse: [ self bid: 0.35 because: 'many edges go back: a layered drawing reverses them' on: aBasket ]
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
