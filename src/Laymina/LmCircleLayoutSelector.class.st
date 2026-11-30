"
I propose `LmCircleLayout`: score 0.9 for a ring (`LmGraphProfile>>isRing`), nothing otherwise. See `LmLayoutSelector` for what selectors share and how scores compare.

## Examples

```
LmCircleLayoutSelector instanceDefault
```
"
Class {
	#name : 'LmCircleLayoutSelector',
	#superclass : 'LmLayoutSelector',
	#category : 'Laymina-Advisor',
	#package : 'Laymina',
	#tag : 'Advisor'
}

{ #category : 'accessing' }
LmCircleLayoutSelector >> name [

	^ #circle
]

{ #category : 'accessing' }
LmCircleLayoutSelector >> newLayout [

	^ LmCircleLayout new
]

{ #category : 'proposing' }
LmCircleLayoutSelector >> proposalsFor: aProfile [

	aProfile isRing ifFalse: [ ^ #(  ) ].
	^ self propose: 0.9 because: 'a single cycle: every node on one circle'
]
