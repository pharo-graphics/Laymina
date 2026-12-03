"
I am a point a long edge goes through in a layer it crosses, in an `LmLayering`. I have no extent; my center becomes a waypoint of the edge.

```
   layer 1    [a]
               |
   layer 2     .        <- me: the edge a -> d crosses layer 2
               |
   layer 3     .        <- another dummy
               |
   layer 4    [d]       my center becomes a waypoint of the edge
```

## Examples

```
LmDummyVertex instanceDefault
```

## Usage

`LmLayering>>addChainFor:` creates me; I only matter by identity.
"
Class {
	#name : 'LmDummyVertex',
	#superclass : 'Object',
	#category : 'Laymina-Layouts-Sugiyama',
	#package : 'Laymina',
	#tag : 'Layouts-Sugiyama'
}

{ #category : 'instances' }
LmDummyVertex class >> instanceDefault [

	<sampleInstance>
	^ self new
]

{ #category : 'testing' }
LmDummyVertex >> isDummyVertex [

	^ true
]
