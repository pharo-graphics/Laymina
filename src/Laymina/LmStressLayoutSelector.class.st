"
I propose `LmStressLayout`: score 0.4 up to 300 nodes, nothing beyond, since stress is quadratic in the nodes. See `LmLayoutSelector` for what selectors share and how scores compare.

## Examples

```
LmStressLayoutSelector instanceDefault
```
"
Class {
	#name : 'LmStressLayoutSelector',
	#superclass : 'LmLayoutSelector',
	#category : 'Laymina-Advisor',
	#package : 'Laymina',
	#tag : 'Advisor'
}

{ #category : 'accessing' }
LmStressLayoutSelector >> name [

	^ #stress
]

{ #category : 'accessing' }
LmStressLayoutSelector >> newLayout [

	^ LmStressLayout new
]

{ #category : 'proposing' }
LmStressLayoutSelector >> proposalsFor: aProfile [

	aProfile size > 300 ifTrue: [ ^ #(  ) ].
	^ self propose: 0.4 because: 'up to 300 nodes: stress gives even edge lengths'
]
