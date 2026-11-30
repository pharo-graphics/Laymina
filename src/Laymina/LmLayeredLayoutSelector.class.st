"
I propose `LmSugiyamaLayout`: score 0.7 when at most a quarter of the edges go back (`LmGraphProfile>>backEdgeRatio`), 0.35 otherwise, nothing without edges. See `LmLayoutSelector` for what selectors share and how scores compare.

## Examples

```
LmLayeredLayoutSelector instanceDefault
```
"
Class {
	#name : 'LmLayeredLayoutSelector',
	#superclass : 'LmLayoutSelector',
	#category : 'Laymina-Advisor',
	#package : 'Laymina',
	#tag : 'Advisor'
}

{ #category : 'accessing' }
LmLayeredLayoutSelector >> name [

	^ #layered
]

{ #category : 'accessing' }
LmLayeredLayoutSelector >> newLayout [

	^ LmSugiyamaLayout new
]

{ #category : 'proposing' }
LmLayeredLayoutSelector >> proposalsFor: aProfile [

	aProfile hasEdges ifFalse: [ ^ #(  ) ].
	^ aProfile backEdgeRatio <= 0.25
		  ifTrue: [ self propose: 0.7 because: 'at most a quarter of the edges go back: most edges can point one way' ]
		  ifFalse: [ self propose: 0.35 because: 'many edges go back: a layered drawing reverses them' ]
]
