"
I pack circles of given radii side by side without overlap, and compute the smallest circle enclosing them. I hold the circles of one packing; `LmCirclePackLayout` creates me with the radii of the nodes of a level and reads their centers, and with circles already placed to get the circle its container grows around.

```
   front chain: the circles on the outside, a ring
        (2)--(5)
       /        \       a new circle touches two neighbors
     (1)  (3)   (4)     of the chain where it stays closest to
       \        /       the origin; one overlapping the chain
        (6)--(7)        cuts it and is placed again
```

## Examples

```
LmCirclePackRun exampleFiveCircles
```

## Design Rationale

- I follow d3-hierarchy (`packSiblings`, `packEnclose`) so drawings can be compared with d3's: front-chain packing of Wang et al., then Welzl's smallest enclosing circle of the chain.
- Circles keep the order given: the first is at the origin, the second beside it, the third touches both. Sorting by size is left to the caller.
- Welzl's algorithm runs without shuffling the circles, so the result is deterministic; its expected linear time becomes quadratic at worst, on the chain only.

## Usage

1. `LmCirclePackRun radii:` packs; `centers` (in the order of the radii), `enclosingCenter`, `enclosingRadius` and `enclosingBounds` answer the result.
2. `LmCirclePackRun centers:radii:` only encloses circles already placed (`LmCirclePackLayout>>contentBoundsOf:`).
3. I am computed once at creation and only read afterwards.

## Implementation Notes

- A circle is a mutable Array (x, y, radius) moved in place; the chain is two arrays of indices (`next`, `previous`), as d3's linked nodes.
- Overlap and enclosure tests use the tolerances of d3 (1e-6, 1e-9 of the radius), so circles touching are not taken as overlapping.
- 300 circles pack in about 2 ms.

## Invariants and Assumptions

- No two circles overlap; every circle lies in the enclosing circle.
- Radii are positive numbers.
"
Class {
	#name : 'LmCirclePackRun',
	#superclass : 'Object',
	#instVars : [
		'circles',
		'enclosing'
	],
	#category : 'Laymina-Layouts-Packing',
	#package : 'Laymina',
	#tag : 'Layouts-Packing'
}

{ #category : 'instance creation' }
LmCirclePackRun class >> centers: aCollection radii: anotherCollection [
	"Answer a run holding circles already placed, of the given centers and radii, and their enclosing circle."

	^ self new setCenters: aCollection radii: anotherCollection
]

{ #category : 'examples' }
LmCirclePackRun class >> exampleFiveCircles [
	"Inspect the centers of five packed circles and the circle enclosing them."

	<example>
	| run |
	run := self instanceFiveCircles.
	^ {
		  run centers.
		  run enclosingCenter.
		  run enclosingRadius } inspect
]

{ #category : 'instances' }
LmCirclePackRun class >> instanceFiveCircles [
	"Five circles of growing radii, packed."

	<sampleInstance>
	^ self radii: #( 30 10 20 15 25 )
]

{ #category : 'instance creation' }
LmCirclePackRun class >> radii: aCollection [
	"Answer a run that packed circles of the radii of aCollection."

	^ self new setRadii: aCollection
]

{ #category : 'accessing' }
LmCirclePackRun >> centers [
	"Answer the centers of the circles, in the order of their radii."

	^ circles collect: [ :each | each first @ each second ]
]

{ #category : 'private' }
LmCirclePackRun >> does: aCircle intersect: anotherCircle [
	"Answer whether the two circles overlap by more than a rounding error."

	| dr dx dy |
	dr := aCircle third + anotherCircle third - 1.0e-6.
	dx := anotherCircle first - aCircle first.
	dy := anotherCircle second - aCircle second.
	^ dr > 0 and: [ dr squared > (dx squared + dy squared) ]
]

{ #category : 'private' }
LmCirclePackRun >> does: aCircle notEnclose: anotherCircle [
	"Answer whether anotherCircle sticks out of aCircle."

	| dr dx dy |
	dr := aCircle third - anotherCircle third.
	dx := anotherCircle first - aCircle first.
	dy := anotherCircle second - aCircle second.
	^ dr < 0 or: [ dr squared < (dx squared + dy squared) ]
]

{ #category : 'private' }
LmCirclePackRun >> does: aCircle weaklyEnclose: anotherCircle [
	"Answer whether aCircle holds anotherCircle, with a tolerance for rounding."

	| dr dx dy |
	dr := aCircle third - anotherCircle third + ((aCircle third max: (anotherCircle third max: 1)) * 1.0e-9).
	dx := anotherCircle first - aCircle first.
	dy := anotherCircle second - aCircle second.
	^ dr > 0 and: [ dr squared > (dx squared + dy squared) ]
]

{ #category : 'private' }
LmCirclePackRun >> does: aCircle weaklyEncloseAll: aCollection [

	^ aCollection allSatisfy: [ :each | self does: aCircle weaklyEnclose: each ]
]

{ #category : 'private' }
LmCirclePackRun >> enclose: aCollection [
	"Answer the smallest circle holding the circles of aCollection (Welzl's algorithm, move to front)."

	| list basis circle index |
	list := aCollection asArray.
	basis := #(  ).
	circle := nil.
	index := 1.
	[ index <= list size ] whileTrue: [
		(circle isNotNil and: [ self does: circle weaklyEnclose: (list at: index) ])
			ifTrue: [ index := index + 1 ]
			ifFalse: [
				basis := self extend: basis with: (list at: index).
				circle := self encloseBasis: basis.
				index := 1 ] ].
	^ circle
]

{ #category : 'private' }
LmCirclePackRun >> encloseBasis2: aCircle and: anotherCircle [

	| x21 y21 r21 l |
	x21 := anotherCircle first - aCircle first.
	y21 := anotherCircle second - aCircle second.
	r21 := anotherCircle third - aCircle third.
	l := (x21 squared + y21 squared) sqrt.
	l isZero ifTrue: [
		^ (aCircle third >= anotherCircle third
			   ifTrue: [ aCircle ]
			   ifFalse: [ anotherCircle ]) copy ].
	^ Array
		  with: aCircle first + anotherCircle first + (x21 / l * r21) / 2
		  with: aCircle second + anotherCircle second + (y21 / l * r21) / 2
		  with: l + aCircle third + anotherCircle third / 2
]

{ #category : 'private' }
LmCirclePackRun >> encloseBasis3: aCircle and: bCircle and: cCircle [
	"Answer the circle touching the three circles from outside, holding them (Apollonius' problem, as d3 solves it)."

	| x1 y1 r1 a2 a3 b2 b3 c2 c3 d1 d2 d3 ab xa xb ya yb qa qb qc r |
	x1 := aCircle first.
	y1 := aCircle second.
	r1 := aCircle third.
	a2 := x1 - bCircle first.
	a3 := x1 - cCircle first.
	b2 := y1 - bCircle second.
	b3 := y1 - cCircle second.
	c2 := bCircle third - r1.
	c3 := cCircle third - r1.
	d1 := x1 squared + y1 squared - r1 squared.
	d2 := d1 - bCircle first squared - bCircle second squared + bCircle third squared.
	d3 := d1 - cCircle first squared - cCircle second squared + cCircle third squared.
	ab := a3 * b2 - (a2 * b3).
	xa := b2 * d3 - (b3 * d2) / (ab * 2) - x1.
	xb := b3 * c2 - (b2 * c3) / ab.
	ya := a3 * d2 - (a2 * d3) / (ab * 2) - y1.
	yb := a2 * c3 - (a3 * c2) / ab.
	qa := xb squared + yb squared - 1.
	qb := 2 * (r1 + (xa * xb) + (ya * yb)).
	qc := xa squared + ya squared - r1 squared.
	r := (qa abs > 1.0e-6
		      ifTrue: [ qb + (qb squared - (4 * qa * qc) max: 0) sqrt / (2 * qa) ]
		      ifFalse: [ qc / qb ]) negated.
	^ Array with: x1 + xa + (xb * r) with: y1 + ya + (yb * r) with: r
]

{ #category : 'private' }
LmCirclePackRun >> encloseBasis: anArray [
	"Answer the smallest circle holding the one, two or three circles of anArray, all touching it."

	anArray size = 1 ifTrue: [ ^ anArray first copy ].
	anArray size = 2 ifTrue: [ ^ self encloseBasis2: anArray first and: anArray second ].
	^ self encloseBasis3: anArray first and: anArray second and: anArray third
]

{ #category : 'accessing' }
LmCirclePackRun >> enclosingBounds [
	"Answer the square around the enclosing circle."

	^ self enclosingCenter - enclosing third extent: (2 * enclosing third) asPoint
]

{ #category : 'accessing' }
LmCirclePackRun >> enclosingCenter [

	^ enclosing first @ enclosing second
]

{ #category : 'accessing' }
LmCirclePackRun >> enclosingRadius [

	^ enclosing third
]

{ #category : 'private' }
LmCirclePackRun >> extend: aBasis with: aCircle [
	"Answer the smallest basis (one to three circles) whose enclosing circle holds aCircle and the circles of aBasis (Welzl)."

	(self does: aCircle weaklyEncloseAll: aBasis) ifTrue: [ ^ { aCircle } ].
	aBasis do: [ :each |
		((self does: aCircle notEnclose: each) and: [ self does: (self encloseBasis2: each and: aCircle) weaklyEncloseAll: aBasis ])
			ifTrue: [
				^ {
					  each.
					  aCircle } ] ].
	1 to: aBasis size - 1 do: [ :i |
		i + 1 to: aBasis size do: [ :j |
			| bi bj |
			bi := aBasis at: i.
			bj := aBasis at: j.
			((self does: (self encloseBasis2: bi and: bj) notEnclose: aCircle) and: [
				 (self does: (self encloseBasis2: bi and: aCircle) notEnclose: bj) and: [
					 (self does: (self encloseBasis2: bj and: aCircle) notEnclose: bi) and: [
						 self does: (self encloseBasis3: bi and: bj and: aCircle) weaklyEncloseAll: aBasis ] ] ]) ifTrue: [
					^ {
						  bi.
						  bj.
						  aCircle } ] ] ].
	^ self error: 'No circle encloses the basis'
]

{ #category : 'private' }
LmCirclePackRun >> overlapOf: anIndex after: aIndex and: bIndex next: nextArray previous: previousArray [
	"Answer the circle of the front chain overlapping the circle at anIndex, placed between the circles at aIndex and bIndex, as an association: #b -> its index when it follows bIndex, #a -> its index when it precedes aIndex; nil when none does. The chain is searched from both sides at once, the side with the smaller sum of radii first."

	| j k sj sk |
	j := nextArray at: bIndex.
	k := previousArray at: aIndex.
	sj := (circles at: bIndex) third.
	sk := (circles at: aIndex) third.
	[
		sj <= sk
			ifTrue: [
				(self does: (circles at: j) intersect: (circles at: anIndex)) ifTrue: [ ^ #b -> j ].
				sj := sj + (circles at: j) third.
				j := nextArray at: j ]
			ifFalse: [
				(self does: (circles at: k) intersect: (circles at: anIndex)) ifTrue: [ ^ #a -> k ].
				sk := sk + (circles at: k) third.
				k := previousArray at: k ].
		j ~= (nextArray at: k) ] whileTrue.
	^ nil
]

{ #category : 'private' }
LmCirclePackRun >> pack [
	"Place the circles side by side, none overlapping, the first one at the origin, and compute the smallest circle enclosing them."

	circles isEmpty ifTrue: [ ^ enclosing := Array with: 0.0 with: 0.0 with: 0.0 ].
	circles size >= 2 ifTrue: [
		circles first at: 1 put: circles second third negated.
		circles second at: 1 put: circles first third ].
	circles size >= 3 ifTrue: [ ^ self packFrontChain ].
	enclosing := self enclose: circles
]

{ #category : 'private' }
LmCirclePackRun >> packFrontChain [
	"Place the fourth circle and the next ones, each touching two neighbors on the front chain (the circles on the outside, a ring of indices) where it stays closest to the origin; when it overlaps a circle of the chain, the chain is cut there and the circle is placed again (Wang et al., as d3 does it). Then enclose the chain."

	| size next previous a b index overlap best score c chain |
	size := circles size.
	next := Array new: size.
	previous := Array new: size.
	self place: circles third besides: circles second and: circles first.
	next
		at: 1 put: 2;
		at: 2 put: 3;
		at: 3 put: 1.
	previous
		at: 1 put: 3;
		at: 2 put: 1;
		at: 3 put: 2.
	a := 1.
	b := 2.
	index := 4.
	[ index <= size ] whileTrue: [
		self place: (circles at: index) besides: (circles at: a) and: (circles at: b).
		overlap := self
			           overlapOf: index
			           after: a
			           and: b
			           next: next
			           previous: previous.
		overlap
			ifNotNil: [
				overlap key = #b
					ifTrue: [ b := overlap value ]
					ifFalse: [ a := overlap value ].
				next at: a put: b.
				previous at: b put: a ]
			ifNil: [
				previous at: index put: a.
				next at: index put: b.
				next at: a put: index.
				previous at: b put: index.
				b := index.
				best := self scoreOf: a next: next.
				c := next at: index.
				[ c ~= b ] whileTrue: [
					(score := self scoreOf: c next: next) < best ifTrue: [
						a := c.
						best := score ].
					c := next at: c ].
				b := next at: a.
				index := index + 1 ] ].
	chain := OrderedCollection with: (circles at: b).
	c := next at: b.
	[ c ~= b ] whileTrue: [
		chain add: (circles at: c).
		c := next at: c ].
	enclosing := self enclose: chain
]

{ #category : 'private' }
LmCirclePackRun >> place: aCircle besides: bCircle and: anotherCircle [
	"Move aCircle so that it touches bCircle and anotherCircle, on the left of the line from anotherCircle to bCircle (d3's place)."

	| dx dy d2 a2 b2 x y |
	dx := bCircle first - anotherCircle first.
	dy := bCircle second - anotherCircle second.
	d2 := dx squared + dy squared.
	d2 isZero ifTrue: [
		aCircle at: 1 put: anotherCircle first + aCircle third.
		aCircle at: 2 put: anotherCircle second.
		^ self ].
	a2 := (anotherCircle third + aCircle third) squared.
	b2 := (bCircle third + aCircle third) squared.
	a2 > b2
		ifTrue: [
			x := d2 + b2 - a2 / (2 * d2).
			y := (b2 / d2 - x squared max: 0) sqrt.
			aCircle at: 1 put: bCircle first - (x * dx) - (y * dy).
			aCircle at: 2 put: bCircle second - (x * dy) + (y * dx) ]
		ifFalse: [
			x := d2 + a2 - b2 / (2 * d2).
			y := (a2 / d2 - x squared max: 0) sqrt.
			aCircle at: 1 put: anotherCircle first + (x * dx) - (y * dy).
			aCircle at: 2 put: anotherCircle second + (x * dy) + (y * dx) ]
]

{ #category : 'private' }
LmCirclePackRun >> scoreOf: anIndex next: anArray [
	"Answer how far from the origin the point between the circle at anIndex and the next one on the front chain is, weighted by their radii: the chain is entered again where it is closest to the origin."

	| a b ab dx dy |
	a := circles at: anIndex.
	b := circles at: (anArray at: anIndex).
	ab := a third + b third.
	dx := a first * b third + (b first * a third) / ab.
	dy := a second * b third + (b second * a third) / ab.
	^ dx squared + dy squared
]

{ #category : 'initialization' }
LmCirclePackRun >> setCenters: aCollection radii: anotherCollection [

	circles := aCollection asArray
		           with: anotherCollection asArray
		           collect: [ :center :radius | Array with: center x asFloat with: center y asFloat with: radius asFloat ].
	enclosing := self enclose: circles
]

{ #category : 'initialization' }
LmCirclePackRun >> setRadii: aCollection [

	circles := aCollection asArray collect: [ :each | Array with: 0.0 with: 0.0 with: each asFloat ].
	self pack
]
