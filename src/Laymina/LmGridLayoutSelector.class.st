"
I propose `LmGridLayout`: score 1 for fewer than 3 nodes or no edge, 0.1 otherwise, since a grid ignores the edges: I always propose something, so that the advisor always has a proposal. See `LmLayoutSelector` for what selectors share and how scores compare.

## Examples

```
LmGridLayoutSelector instanceDefault
```
"
Class {
	#name : 'LmGridLayoutSelector',
	#superclass : 'LmLayoutSelector',
	#category : 'Laymina-Advisor',
	#package : 'Laymina',
	#tag : 'Advisor'
}

{ #category : 'accessing' }
LmGridLayoutSelector >> name [

	^ #grid
]

{ #category : 'accessing' }
LmGridLayoutSelector >> newLayout [

	^ LmGridLayout new
]

{ #category : 'proposing' }
LmGridLayoutSelector >> proposalsFor: aProfile [

	aProfile size < 3 ifTrue: [ ^ self propose: 1 because: 'fewer than 3 nodes: nothing to arrange but their places' ].
	aProfile maximumDegree = 0 ifTrue: [ ^ self propose: 1 because: 'no edge: nodes only need places' ].
	^ self propose: 0.1 because: 'a grid ignores the edges'
]
