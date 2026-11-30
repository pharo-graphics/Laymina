"
I propose `LmBalloonTreeLayout`: score 0.8 for a forest whose leaves are four fifths of the nodes at least, 0.6 for another forest, nothing for a graph with a cycle. See `LmLayoutSelector` for what selectors share and how scores compare.

## Examples

```
LmBalloonTreeLayoutSelector instanceDefault
```
"
Class {
	#name : 'LmBalloonTreeLayoutSelector',
	#superclass : 'LmLayoutSelector',
	#category : 'Laymina-Advisor',
	#package : 'Laymina',
	#tag : 'Advisor'
}

{ #category : 'accessing' }
LmBalloonTreeLayoutSelector >> name [

	^ #balloonTree
]

{ #category : 'accessing' }
LmBalloonTreeLayoutSelector >> newLayout [

	^ LmBalloonTreeLayout new
]

{ #category : 'proposing' }
LmBalloonTreeLayoutSelector >> proposalsFor: aProfile [

	aProfile isForest ifFalse: [ ^ #(  ) ].
	^ aProfile leafRatio >= 0.8
		  ifTrue: [ self propose: 0.8 because: 'a forest whose leaves are four fifths of the nodes at least: balloons keep it compact' ]
		  ifFalse: [ self propose: 0.6 because: 'a forest, but with deep branches: a tree shows them better' ]
]
