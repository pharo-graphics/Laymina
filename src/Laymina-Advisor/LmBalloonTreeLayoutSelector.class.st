"
I bid `LmBalloonTreeLayout`: fit 0.8 for a forest whose leaves are four fifths of the nodes at least, 0.6 for another forest, nothing for a graph with a cycle. My cost is the nodes and the edges. See `LmLayoutSelector` for what selectors share and how fits compare.

## Examples

```
LmBalloonTreeLayoutSelector instanceDefault
```
"
Class {
	#name : 'LmBalloonTreeLayoutSelector',
	#superclass : 'LmLayoutSelector',
	#category : 'Laymina-Advisor-Advisor',
	#package : 'Laymina-Advisor',
	#tag : 'Advisor'
}

{ #category : 'bidding' }
LmBalloonTreeLayoutSelector >> bidOn: aBasket [

	| profile |
	profile := aBasket profile.
	profile isForest ifFalse: [ ^ self ].
	profile leafRatio >= 0.8
		ifTrue: [
		self bid: 0.8 because: 'a forest whose leaves are four fifths of the nodes at least: balloons keep it compact' on: aBasket ]
		ifFalse: [ self bid: 0.6 because: 'a forest, but with deep branches: a tree shows them better' on: aBasket ]
]

{ #category : 'bidding' }
LmBalloonTreeLayoutSelector >> costFor: aProfile [
	"One pass over the nodes and the edges."

	^ aProfile size + aProfile edgeCount
]

{ #category : 'accessing' }
LmBalloonTreeLayoutSelector >> name [

	^ #balloonTree
]

{ #category : 'accessing' }
LmBalloonTreeLayoutSelector >> newLayout [

	^ LmBalloonTreeLayout new
]
