"
I propose `LmTreeLayout`: score 0.8 for a forest whose leaves are less than four fifths of the nodes, 0.6 for another forest, nothing for a graph with a cycle. See `LmLayoutSelector` for what selectors share and how scores compare.

## Examples

```
LmTreeLayoutSelector instanceDefault
```
"
Class {
	#name : 'LmTreeLayoutSelector',
	#superclass : 'LmLayoutSelector',
	#category : 'Laymina-Advisor',
	#package : 'Laymina',
	#tag : 'Advisor'
}

{ #category : 'accessing' }
LmTreeLayoutSelector >> name [

	^ #tree
]

{ #category : 'accessing' }
LmTreeLayoutSelector >> newLayout [

	^ LmTreeLayout new
]

{ #category : 'proposing' }
LmTreeLayoutSelector >> proposalsFor: aProfile [

	aProfile isForest ifFalse: [ ^ #(  ) ].
	^ aProfile leafRatio >= 0.8
		  ifTrue: [ self propose: 0.6 because: 'a forest, but mostly leaves: balloons are more compact' ]
		  ifFalse: [ self propose: 0.8 because: 'a forest with deep branches: levels show the depth' ]
]
