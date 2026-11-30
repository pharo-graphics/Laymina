"
I propose `LmCenteredCircleLayout`: score 0.85 when a node is joined to nine tenths of the others at least (`LmGraphProfile>>hasHub`), nothing otherwise. See `LmLayoutSelector` for what selectors share and how scores compare.

## Examples

```
LmCenteredCircleLayoutSelector instanceDefault
```
"
Class {
	#name : 'LmCenteredCircleLayoutSelector',
	#superclass : 'LmLayoutSelector',
	#category : 'Laymina-Advisor',
	#package : 'Laymina',
	#tag : 'Advisor'
}

{ #category : 'accessing' }
LmCenteredCircleLayoutSelector >> name [

	^ #centeredCircle
]

{ #category : 'accessing' }
LmCenteredCircleLayoutSelector >> newLayout [

	^ LmCenteredCircleLayout new
]

{ #category : 'proposing' }
LmCenteredCircleLayoutSelector >> proposalsFor: aProfile [

	aProfile hasHub ifFalse: [ ^ #(  ) ].
	^ self propose: 0.85 because: 'a hub joined to nine tenths of the other nodes at least goes in the middle'
]
