"
I bid `LmConcentricLayout`: fit 0.75 when a graph that is not a forest has a few hubs (`LmGraphProfile>>hubCount`, two to six) and nine tenths of its nodes at least are hubs or neighbors of one (`LmGraphProfile>>hubCoverage`), nothing otherwise. My cost is the nodes and the edges. See `LmLayoutSelector` for what selectors share and how fits compare.

```
   a few hubs, each with many leaves     the hubs in the middle,
                                         their leaves on a ring around
     x   x       y   y                        x  y  x  y
      \ /         \ /                      y             x
       H1 ------- H2             ->       x    H1  H2     y
        \         /                        y     H3      x
         \       /                            x  y  x  y
          H3 - z z
```

## Examples

```
LmConcentricLayoutSelector instanceDefault
```

## Design Rationale

- One hub joined to almost every node goes to `LmCenteredCircleLayoutSelector` (0.85), which ranks above me; a tree with hubs goes to the tree selectors, so I bid nothing on a forest.
- My fit is above that of layers (0.7): a graph whose few hubs reach nearly everything reads better from the hubs outward than in layers, whatever the edge directions.
"
Class {
	#name : 'LmConcentricLayoutSelector',
	#superclass : 'LmLayoutSelector',
	#category : 'Laymina-Advisor-Advisor',
	#package : 'Laymina-Advisor',
	#tag : 'Advisor'
}

{ #category : 'bidding' }
LmConcentricLayoutSelector >> bidOn: aBasket [

	| profile |
	profile := aBasket profile.
	profile isForest ifTrue: [ ^ self ].
	(profile hubCount between: 2 and: 6) ifFalse: [ ^ self ].
	profile hubCoverage < 0.9 ifTrue: [ ^ self ].
	self
		bid: 0.75
		because: 'a few hubs reach nine tenths of the nodes: hubs in the middle, the others on rings around them'
		on: aBasket
]

{ #category : 'bidding' }
LmConcentricLayoutSelector >> costFor: aProfile [
	"One pass over the nodes and the edges, then a sort of the nodes."

	^ aProfile size + aProfile edgeCount
]

{ #category : 'accessing' }
LmConcentricLayoutSelector >> name [

	^ #concentric
]

{ #category : 'accessing' }
LmConcentricLayoutSelector >> newLayout [

	^ LmConcentricLayout new
]
