"
I bid `LmForceLayout`: fit 0.95 from 1000 nodes, the only layout here that scales; 0.4 above 300 nodes, too many for stress; 0.3 otherwise. My cost is iterations times (n log n + edges). See `LmLayoutSelector` for what selectors share and how fits compare.

## Examples

```
LmForceLayoutSelector instanceDefault
```
"
Class {
	#name : 'LmForceLayoutSelector',
	#superclass : 'LmLayoutSelector',
	#category : 'Laymina-Advisor-Advisor',
	#package : 'Laymina-Advisor',
	#tag : 'Advisor'
}

{ #category : 'bidding' }
LmForceLayoutSelector >> bidOn: aBasket [

	| size |
	size := aBasket profile size.
	size >= 1000 ifTrue: [ ^ self bid: 0.95 because: '1000 nodes or more: the only layout here that scales' on: aBasket ].
	size > 300 ifTrue: [ ^ self bid: 0.4 because: 'more than 300 nodes: too many for stress' on: aBasket ].
	self bid: 0.3 because: 'fits any graph, less regular than stress' on: aBasket
]

{ #category : 'bidding' }
LmForceLayoutSelector >> costFor: aProfile [
	"Iterations times (n log n + edges): a quadtree per step for the repulsion (Barnes-Hut), springs along the edges."

	| n |
	n := aProfile size max: 2.
	^ self newLayout iterations * (n * (n log: 2) + aProfile edgeCount)
]

{ #category : 'accessing' }
LmForceLayoutSelector >> name [

	^ #force
]

{ #category : 'accessing' }
LmForceLayoutSelector >> newLayout [

	^ LmForceLayout new
]
